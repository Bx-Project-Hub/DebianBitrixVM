#!/usr/bin/env python3
"""Bind a name to the existing default vhost without changing portal files."""

import fcntl
import os
from pathlib import Path
import re
import secrets
import shutil
import signal
import stat
import subprocess
import sys
import tempfile
import time

NGINX = Path("/etc/nginx")
DEFAULT = NGINX / "sites-available/default.conf"
ENABLED = NGINX / "sites-enabled/default.conf"
APACHE = Path("/etc/apache2")
APACHE_DEFAULT = APACHE / "sites-available/default.conf"
APACHE_ENABLED = APACHE / "sites-enabled/default.conf"
APACHE_SERVER = re.compile(r"^[ \t]*Server(?:Name|Alias)\b")
POOL_DOMAIN = NGINX / "bitrixvm-pool-domain"
ACME_ROOT = Path("/var/lib/letsencrypt")
RENEW_HOOK = Path("/etc/letsencrypt/renewal-hooks/deploy/bitrixvm-reload-nginx")
SERVER_NAME = re.compile(r"(?m)^(\s*server_name\s+)[^;]+;[ \t]*$")
ACME_LOCATION = """    # BitrixVM pool ACME
    location ^~ /.well-known/acme-challenge/ {
        root /var/lib/letsencrypt;
        try_files $uri =404;
    }
    # End BitrixVM pool ACME"""
SSL_INCLUDE = re.compile(r"(?m)^([ \t]*)include ssl_conf/(ssl_default|ssl_bitrixvm_pool)\.conf;[ \t]*$")
HOSTNAME = re.compile(r"(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}", re.ASCII)


def run(*args, timeout=30):
    result = subprocess.run(args, text=True, capture_output=True, timeout=timeout)
    if result.returncode:
        raise RuntimeError(f"{args[0]}: {result.stderr.strip() or result.stdout.strip()}")
    return result.stdout.strip(), result.stderr.strip()


def atomic_write(path, data, default_mode=0o644, validate_php=False):
    previous = path.stat() if path.exists() else None
    mode = stat.S_IMODE(previous.st_mode) if previous else default_mode
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as handle:
        temp = Path(handle.name)
        try:
            if previous:
                os.fchown(handle.fileno(), previous.st_uid, previous.st_gid)
            os.fchmod(handle.fileno(), mode)
            handle.write(data)
            handle.flush()
            os.fsync(handle.fileno())
            if validate_php:
                run("php", "-l", str(temp))
            temp.replace(path)
        finally:
            temp.unlink(missing_ok=True)


def reload_nginx():
    _, diagnostic = run("nginx", "-t")
    if "conflicting server name" in diagnostic:
        raise RuntimeError(diagnostic)
    run("systemctl", "reload", "nginx")


def reload_apache():
    run("apache2ctl", "configtest")
    run("systemctl", "reload", "apache2")


def curl(url, origin=False, status=False):
    args = ["curl", "--noproxy", "*", "--silent", "--show-error", "--max-time", "12"]
    if origin:
        host = url.split("/")[2]
        port = 443 if url.startswith("https:") else 80
        args += ["--resolve", f"{host}:{port}:127.0.0.1"]
    if status:
        args += ["--output", "/dev/null", "--write-out", "%{http_code}", url]
    else:
        args += ["--fail", "--location", "--max-redirs", "4", url]
    return run(*args)[0]


def check_acme(host, token):
    url = f"http://{host}/.well-known/acme-challenge/{token}"
    last_error = ""
    for origin in (True, False):
        for attempt in range(5):
            try:
                if curl(url, origin=origin) == token:
                    break
                last_error = "unexpected challenge body"
            except RuntimeError as error:
                last_error = str(error)
            if attempt < 4:
                time.sleep(1)
        else:
            layer = "origin" if origin else "public route"
            raise RuntimeError(f"HTTP-01 challenge failed for {host} ({layer}): {last_error}")


def check_endpoints(host, origin):
    for path, accepted in (("/", {"200", "301", "302", "303", "307", "308"}),
                           ("/bitrix/subws/", {"400", "426"}),
                           ("/bitrix/sub/", {"400", "426"})):
        failure = ""
        for attempt in range(5):
            try:
                code = curl(f"https://{host}{path}", origin=origin, status=True)
                if code in accepted:
                    break
                failure = f"HTTP {code}"
            except RuntimeError as error:
                failure = str(error)
            if attempt < 4:
                time.sleep(1)
        else:
            raise RuntimeError(f"{host}{path}: {failure} ({'origin' if origin else 'public'})")
        print(f"{host}{path}: HTTP {code} ({'origin' if origin else 'public'})", flush=True)


def render_apache_config(original, names):
    lines = [line for line in original.splitlines() if not APACHE_SERVER.match(line)]
    for index, line in enumerate(lines):
        if re.match(r"^[ \t]*<VirtualHost\s+[^>]*>[ \t]*$", line):
            insert = [f"ServerName  {names[0]}"]
            if len(names) > 1:
                insert.append("ServerAlias " + " ".join(names[1:]))
            lines[index + 1:index + 1] = insert
            break
    else:
        raise RuntimeError("The default Apache vhost has an unsupported layout")
    return "\n".join(lines) + ("\n" if original.endswith("\n") else "")


def ensure_ipv6_listen(config):
    for port in ("80", "443"):
        if re.search(rf"(?m)^\s*listen\s+\[::\]:{port}\b", config):
            continue
        pattern = re.compile(rf"(?m)^(\s*)listen\s+{port}([^;]*);[ \t]*$")
        config = pattern.sub(
            lambda match: (f"{match[1]}listen {port}{match[2]};\n"
                           f"{match[1]}listen [::]:{port}{match[2]};"),
            config,
        )
    return config


def render_config(original, names):
    config, count = SERVER_NAME.subn(
        lambda match: f"{match[1]}_ {' '.join(names)};", original
    )
    if count != 2 or not SSL_INCLUDE.search(config):
        raise RuntimeError("The default Nginx vhost has an unsupported layout")
    config = ensure_ipv6_listen(config)
    if ACME_LOCATION not in config:
        config = re.sub(
            r"(?m)^(    server_name_in_redirect off;)$",
            lambda match: f"{match[0]}\n\n{ACME_LOCATION}",
            config,
        )
    if config.count(ACME_LOCATION) != 2:
        raise RuntimeError("Could not configure two ACME locations")
    # Keep an existing .htsecure redirect while allowing ACME requests on port 80.
    return config.replace("rewrite ^(.*)$ https://$host$1 permanent;",
                          r"rewrite ^(?!/\.well-known/acme-challenge/)(.*)$ https://$host$1 permanent;")


def update_mobile_urls(content):
    for old, new in (
        (b"http://#DOMAIN#:8893/bitrix/sub/", b"http://#DOMAIN#/bitrix/sub/"),
        (b"https://#DOMAIN#:8894/bitrix/sub/", b"https://#DOMAIN#/bitrix/sub/"),
    ):
        pattern = (rb"""(['"]path_to_mobile_listener(?:_secure)?['"][ \t]*=>[ \t]*['"])"""
                   + re.escape(old) + rb"""(['"])""")
        content = re.sub(pattern, lambda match: match[1] + new + match[2], content)
    return content


def bind(domain, root, email, with_www):
    if not HOSTNAME.fullmatch(domain) or len(domain) > 253:
        raise RuntimeError("Invalid domain")
    if email and not re.fullmatch(r"[^@\s]+@[^@\s]+\.[A-Za-z]{2,}", email):
        raise RuntimeError("Invalid ACME email")
    if not root.is_dir() or not DEFAULT.is_file() or not ENABLED.samefile(DEFAULT):
        raise RuntimeError("The existing primary portal vhost was not found")
    if not APACHE_DEFAULT.is_file() or not APACHE_ENABLED.exists() or not APACHE_ENABLED.samefile(APACHE_DEFAULT):
        raise RuntimeError("The default Apache vhost was not found")

    site = DEFAULT.read_text()
    if not re.search(r'(?m)^\s*root\s+"?' + re.escape(str(root)) + r'"?\s*;', site):
        raise RuntimeError("The default vhost does not point to the selected portal")
    previous_domain = POOL_DOMAIN.read_text().strip() if POOL_DOMAIN.exists() else ""
    if not previous_domain and any(item.split(";")[0].split()[1:] != ["_"]
                                   for item in (m[0] for m in SERVER_NAME.finditer(site))):
        raise RuntimeError("The default vhost already has manually configured names")
    if previous_domain and previous_domain != domain:
        raise RuntimeError(f"Primary domain already bound to {previous_domain}; preserve that domain or migrate it explicitly")
    names = [domain, f"www.{domain}"] if with_www else [domain]
    config = render_config(site, names)
    apache_config = render_apache_config(APACHE_DEFAULT.read_text(), names)
    ssl_target = NGINX / "ssl_conf/ssl_bitrixvm_pool.conf"
    paths = [DEFAULT, APACHE_DEFAULT, ssl_target, POOL_DOMAIN, RENEW_HOOK]
    settings = root / "bitrix/.settings.php"
    mobile_settings = None
    if settings.is_file() and not settings.is_symlink():
        original_settings = settings.read_bytes()
        candidate = update_mobile_urls(original_settings)
        if candidate != original_settings:
            mobile_settings = candidate
            paths.append(settings)
    backup_root = Path("/root/backup_vm_menu")
    backup_root.mkdir(mode=0o700, exist_ok=True)
    backup = Path(tempfile.mkdtemp(prefix="pool-domain.", dir=backup_root))
    originals = {}
    for path in paths:
        if path.exists():
            copy = backup / str(path).lstrip("/").replace("/", "_")
            shutil.copy2(path, copy)
            if path.read_bytes() != copy.read_bytes():
                raise RuntimeError(f"Backup verification failed for {path}")
            originals[path] = copy
    print(f"Verified backup: {backup}", flush=True)

    challenge_dir = ACME_ROOT / ".well-known/acme-challenge"
    challenge_dir.mkdir(parents=True, mode=0o755, exist_ok=True)
    token = "bitrixvm-" + secrets.token_hex(18)
    probe = challenge_dir / token
    changed = set()

    def update(path, data, mode=0o644, validate_php=False):
        if not path.exists() or path.read_bytes() != data:
            atomic_write(path, data, mode, validate_php)
            changed.add(path)

    try:
        update(DEFAULT, config.encode())
        update(APACHE_DEFAULT, apache_config.encode())
        if DEFAULT in changed:
            reload_nginx()
        if APACHE_DEFAULT in changed:
            reload_apache()
        atomic_write(probe, token.encode())
        for host in names:
            check_acme(host, token)

        cert_name = f"bitrixvm-pool-{domain}"
        args = ["certbot", "certonly", "--webroot", "--webroot-path", str(ACME_ROOT),
                "--non-interactive", "--agree-tos", "--keep-until-expiring", "--expand",
                "--cert-name", cert_name]
        args += ["--email", email] if email else ["--register-unsafely-without-email"]
        for host in names:
            args += ["-d", host]
        run(*args, timeout=240)
        cert_dir = Path("/etc/letsencrypt/live") / cert_name
        cert, key = cert_dir / "fullchain.pem", cert_dir / "privkey.pem"
        run("openssl", "x509", "-in", str(cert), "-noout", "-checkend", "86400")
        for host in names:
            code, _ = run("openssl", "x509", "-in", str(cert), "-noout", "-checkhost", host)
            if " does match certificate" not in code:
                raise RuntimeError(f"Certificate does not cover {host}")
        update(ssl_target, f"ssl_certificate {cert};\nssl_certificate_key {key};\n".encode())
        update(DEFAULT, SSL_INCLUDE.sub(r"\1include ssl_conf/ssl_bitrixvm_pool.conf;", config).encode())
        if DEFAULT in changed or ssl_target in changed:
            reload_nginx()
        for host in names:
            check_endpoints(host, origin=True)
            check_endpoints(host, origin=False)
        if curl("http://127.0.0.1:8895/bitrix/pub/", status=True) not in {"200", "400"}:
            raise RuntimeError("The internal Push&Pull publishing endpoint is unavailable")
        print("Internal Push&Pull publisher responded on 127.0.0.1:8895", flush=True)
        RENEW_HOOK.parent.mkdir(parents=True, exist_ok=True)
        update(RENEW_HOOK, b"#!/bin/sh\nexec systemctl reload nginx\n", 0o755)
        if mobile_settings is not None:
            update(settings, mobile_settings, validate_php=True)
            print("Generated Bitrix mobile listener URLs now use ports 80/443", flush=True)
        update(POOL_DOMAIN, (domain + "\n").encode())
    except (OSError, RuntimeError, subprocess.SubprocessError) as error:
        for path in sorted(changed):
            if path in originals:
                atomic_write(path, originals[path].read_bytes())
            else:
                path.unlink(missing_ok=True)
        if DEFAULT in changed or ssl_target in changed:
            reload_nginx()
        if APACHE_DEFAULT in changed:
            reload_apache()
        raise RuntimeError(f"{error}. Configuration restored from {backup}") from error
    finally:
        probe.unlink(missing_ok=True)
    if changed:
        print("Configuration changed")


def interrupt(signum, _frame):
    raise RuntimeError(f"Domain binding interrupted by signal {signum}")


def main():
    signal.signal(signal.SIGTERM, interrupt)
    signal.signal(signal.SIGINT, interrupt)
    domain, document_root, email, www = sys.argv[1:]
    with open("/run/lock/debianbitrixvm-pool.lock", "w", encoding="utf-8") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        bind(domain, Path(document_root), email, www == "yes")


if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError, subprocess.SubprocessError, ValueError) as err:
        print(err, file=sys.stderr)
        sys.exit(1)
