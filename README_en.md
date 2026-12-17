# **Main Menu**

**Language:** [RU](README.md) · **EN** · [UK](README_uk.md) · [KZ](README_kz.md) · [AZ](README_az.md) · [UZ](README_uz.md) · [TM](README_tm.md) · [TJ](README_tj.md) · [KA](README_ka.md)

![Main Menu](images/main_menu_en.png)

# **Information**
A menu for managing the Bitrix environment, adapted for **Debian 12 / Debian 13**. Debian 13 (trixie) is the primary target: the project replaces the CentOS 9 environment on modern Debian machines.
The environment follows the **official 1C-Bitrix documentation** — the [«Setting up an environment for Debian 13»](https://dev.1c-bitrix.ru/learning/course/index.php?COURSE_ID=32) course (packages, Nginx, PHP, Apache, MySQL/MariaDB, PostgreSQL, Redis, push-server) — and the official Bitrix system requirements. Automation follows the **standard Ansible layout** (`playbooks/` + `roles/` with `defaults`, `vars`, `tasks`, `meta`).

---

## Installation orchestration

The main installer checks the platform and manifests, runs the base setup and applies the mail wrapper and primary site playbooks. Use the full installer on a new environment. Use `update_menu` for an existing menu.

| Debian | Oracle MySQL (`DB_ENGINE=mysql`) | Percona (`DB_ENGINE=percona`) |
| --- | --- | --- |
| 12 (bookworm) | 8.0 | 8.4 LTS |
| 13 (trixie) | 8.4 LTS | 8.4 LTS |

[Installation, update and playbook map (Russian)](docs/ORCHESTRATION.md)


# **Environment Features**
- Fully automatic installation of all necessary components:
  **Ansible, PHP 8.3 (default), MySQL, Nginx, Apache, Redis, Push & Pull server.**
- **Database engine choice: Oracle MySQL or Percona Server 8.4 LTS** (`DB_ENGINE` variable).
- **Composite support**.
- Serving static files **via Brotli**.
- Ability to **use custom Nginx configurations** without modifying the standard ones.
- Support for **full-text search with Sphinx**.
- Option to **install and configure a document conversion server (`LibreOffice`, `ImageMagick`)**.
- Ability to **install and monitor Netdata**.
- **Manage nftables firewall** in the menu: CMS and Bitrix24 input port status, toggle with persistent rules and SSH protection.

---

# **Menu Features**
- View site list.
- Create and delete sites in **core and symbolic link modes**.
- Automatic transfer of agents to **CRON** when creating a site in core mode.
- Issue **Let’s Encrypt SSL certificates**.
- Manage **HTTP → HTTPS redirects**.
- **Change PHP versions**.
- **Configure SMTP** (globally and per site).
- **Update, restart, and shut down the server** through the menu.
- Notification of new menu versions.
- Update the menu **with a single command**:
  ```bash
  update_menu
  ```
- **Two interface languages — Russian and English** — selected automatically from the system locale (`ru_*` → Russian, any other → English); can be forced with the `BS_MENU_LANG` variable.
- **PostgreSQL for Bitrix** — installed and removed from the add-ons menu, with `postgresql.conf` presets selected by the amount of RAM.

---

# **Installation**
### ⚠ **Important:** Install and use the menu **only as the root user**.

#### **Full environment installation on Debian 12 / Debian 13**
##### Installation via `CURL`
```bash
apt install -y curl wget && bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)
```
##### Installation via `WGET`
```bash
apt install -y curl wget && bash <(wget -qO- https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)
```

---

## Choosing the database engine: MySQL or Percona Server
The installer can use **Oracle MySQL** or **Percona Server for MySQL 8.4 LTS**. Both use `mysql.service` and `/etc/mysql/conf.d/99-bitrix.cnf`. The installer configures `mysql_native_password` for compatibility. The code identifies Debian 13 as the tested Percona target.

```bash
# Interactive choice (MySQL by default)
bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)

# Percona Server 8.4 LTS, without questions
DB_ENGINE=percona bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh) </dev/null

# Oracle MySQL, without questions
DB_ENGINE=mysql bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh) </dev/null
```


PHP extensions installed and enabled by default: `intl`, `soap`, `bcmath`, `imap`, `ssh2`
(plus `redis`, `igbinary`, `apcu`, `imagick`, `maxminddb`, `http`); `phpenmod` is applied to both CLI
and Apache SAPI, and switching the PHP version re-installs and re-enables them.

## MySQL/Percona presets by the amount of RAM

During installation, database parameters are selected automatically by the amount of RAM (`MemTotal` from `/proc/meminfo`).

| RAM, GB | Buffer pool | Temp tables | Redo log | Log buffer |
|-----|-----|-----|-----|-----|
| <3 | 768M | 64M | 512M | 32M |
| 3&#8209;6 | 1536M | 96M | 768M | 64M |
| 6&#8209;12 | 3072M | 128M | 1G | 96M |
| 12&#8209;24 | 6144M | 128M | 2G | 128M |
| 24&#8209;48 | 12288M | 256M | 4G | 256M |
| ≥48 | 24576M | 256M | 8G | 256M |

| RAM, GB | Connections | Table cache | Thread cache | IO |
|-----|-----|-----|-----|-----|
| <3 | 40 | 2000 | 64 | 400&nbsp;/&nbsp;800 |
| 3&#8209;6 | 60 | 4000 | 96 | 600&nbsp;/&nbsp;1200 |
| 6&#8209;12 | 80 | 8000 | 128 | 1000&nbsp;/&nbsp;2000 |
| 12&#8209;24 | 85 | 14336 | 128 | 2000&nbsp;/&nbsp;4000 |
| 24&#8209;48 | 200 | 20000 | 256 | 3000&nbsp;/&nbsp;6000 |
| ≥48 | 300 | 32768 | 256 | 4000&nbsp;/&nbsp;8000 |

The preset is chosen by the first matching threshold; it can be forced with a variable:

```bash
MYSQL_PRESET=8g DB_ENGINE=percona bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)
```

Allowed values: `2g`, `4g`, `8g`, `16g`, `32g`, `64g` (default — `auto`). The parameters are written to `/etc/mysql/conf.d/10-bitrix-memory.cnf`.

## PostgreSQL for a Bitrix portal

PostgreSQL is installed from the menu: item `8` → «Additional components» → `4`. MySQL keeps working — the portal chooses the DBMS during installation.

| RAM, GB | Buffer pool | Planner cache | work_mem | Maintenance |
|---|---|---|---|---|
| <3 | 512MB | 1536MB | 4MB | 128MB |
| 3&#8209;6 | 1GB | 3GB | 6MB | 256MB |
| 6&#8209;12 | 2GB | 6GB | 8MB | 512MB |
| 12&#8209;24 | 4GB | 12GB | 12MB | 1GB |
| 24&#8209;48 | 8GB | 24GB | 16MB | 1GB |
| ≥48 | 16GB | 48GB | 24MB | 2GB |

| RAM, GB | Connections | WAL buffer | Temp buffer |
|---|---|---|---|
| <3 | 40 | 16MB | 8MB |
| 3&#8209;6 | 60 | 16MB | 8MB |
| 6&#8209;12 | 80 | 16MB | 16MB |
| 12&#8209;24 | 85 | 16MB | 24MB |
| 24&#8209;48 | 200 | 16MB | 32MB |
| ≥48 | 300 | 16MB | 48MB |

Full parameter names: buffer pool — `shared_buffers`, planner cache — `effective_cache_size`, maintenance — `maintenance_work_mem`, connections — `max_connections`, WAL buffer — `wal_buffers`, temp buffer — `temp_buffers`.

Created automatically: database `bitrix` (`LC_CTYPE='C.UTF-8' TEMPLATE template0`), user `bitrix`, `GRANT CREATE` on schema `public`, extension `pgcrypto`, password authentication in `pg_hba.conf`.

The preset is chosen by the first matching threshold; it can be forced with `BS_POSTGRES_PRESET` in `config.sh`.

## Bundled dependencies (`vendor/`)

Everything that used to be downloaded from third-party sites is stored in the repository —
`vendor/`: the nginx gzip/zstd modules (not shipped by Debian), the push&pull server, the
Bitrix PHP/Nginx/Apache configs, the Bitrix setup script, the Netdata kickstart script and
repository keys. The installer copies `vendor` to `/root/vm_menu/vendor`, verifies
`vendor/CHECKSUMS.sha256` and takes the files from there; the network is used only when a
local copy is missing. Refresh with `tools/vendor-fetch.sh`, verify with
`tools/vendor-fetch.sh --check`. The Debian, deb.sury.org, MySQL/Percona and Netdata
repositories stay external on purpose: they are package and security-update sources, and
bundled copies would be outdated immediately.

### restore.php script — on demand only

`restore.php` deploys a backup archive on the server, so keeping it in a site directory
permanently is unsafe. Unlike `bitrixsetup.php` it is **not** bundled in `vendor/`, is **not**
copied when a site is created, and is placed **only on demand** from the menu
(`8` → `5` → `1`) straight from the official URL
`https://www.1c-bitrix.ru/download/files/scripts/restore.php` (owner — the site user,
mode `0640`). After the portal is restored the script must be removed
(`8` → `5` → `2`). Implemented by the `manage_restore_script` role
(`PLACE` / `REMOVE`) and the `manage_restore_script.yaml` playbook.

The new-site landing page (`index.html`) is rendered from `site_full_tpl/index.j2`: an
install-steps card with the wizard button. It contains no link to `restore.php` — only a
reminder on how to place the script from the menu and delete it after the restore.

Official artifact sources: push&pull server — `https://repo.bitrix24.tech/vm/push-server-0.4.0.tgz`,
PHP/Nginx/Apache configs — `https://dev.1c-bitrix.ru/docs/chm_files/debian.zip`,
installer — `https://www.1c-bitrix.ru/download/scripts/bitrixsetup.php`.

### Integrity checks (SHA256)

Every script, config and package has a checksum. The manifests live in the repository:
`CHECKSUMS.sha256` (root: installer, updater, `tools/`, `repositories/`),
`vm_menu/CHECKSUMS.sha256` (the whole menu: `menu.sh`, `bash_scripts/`, `ansible/` playbooks,
roles, templates and configs) and `vendor/CHECKSUMS.sha256` (bundled packages and files).

Checks run automatically: during installation (`sha256sum -c` over all manifests, mismatch
aborts the install), when updating the menu (downloaded menu is verified before replacing the
working copy), before installing bundled nginx `.deb` packages, and in `vendor_get` before any
bundled file is used. Refresh the manifests with `tools/checksums.sh --update`, verify with
`tools/checksums.sh --check`.

---

# **Menu Update**
If a new menu version is released, update it **with a single command**:
```bash
update_menu
```
The menu can also be updated manually via `CURL` or `WGET`.
When updating, the current version **is automatically backed up** in `/root/backup_vm_menu/`.

The "new version available" banner is shown only when the repository version is **strictly
newer** than the installed one (`sort -V` comparison). Downgrades are never offered: with `2.9.2` installed and `2.9.0` in the
repository there is no banner, and a stale `/root/.cache/debianbitrixvm/new-version` is removed.

#### **Update via `CURL`**
```bash
bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/update_menu.sh)
```
#### **Update via `WGET`**
```bash
bash <(wget -qO- https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/update_menu.sh)
```

---

# **Usage**
The menu is installed in **`/root/vm_menu`**, and for convenience, a **symbolic link** is created:
- `/root/menu.sh` → `/root/vm_menu/menu.sh`

The menu can be launched with the commands:
```bash
./menu.sh   # If in /root
/root/menu.sh   # If in any other directory
```
Additionally, the menu path **is automatically added to `.profile` / `.bashrc`**, so it launches immediately upon **SSH** connection.

---

# **Settings**
The menu is highly configurable.
All parameters can be modified in the file:
```bash
/root/vm_menu/bash_scripts/config.sh
```
By default, everything is pre-configured, but you can adjust the environment as needed.

### Interface language

The menu is bilingual: Russian and English. The language is selected automatically from the system locale:
`ru_RU.UTF-8` (or any `ru_*`) — Russian; any other locale, including `C.UTF-8` and `en_US.UTF-8` — English.

To force it, use the environment variable or the `BS_MENU_LANG` parameter in `config.sh`:

```bash
BS_MENU_LANG=en /root/menu.sh   # English on a server with a Russian locale
BS_MENU_LANG=ru /root/menu.sh   # Russian on a server with an English locale
```

All interface strings live in one file — `/root/vm_menu/bash_scripts/i18n.sh` (dictionaries `MSG_RU` and `MSG_EN`).

---

# **Updates and New Features**
The menu automatically **notifies about new versions**.
Update it with the command:
```bash
update_menu
```
If the menu breaks due to experiments or modifications — just **run the update**, and it **will revert to a working version**.

---

Choose Russian, English or automatic language selection for the menus and prompts. Setting the system locale to `ru_RU.UTF-8` is a separate choice. For unattended installation, set `INSTALL_MENU_LANG=ru|en|auto` and `DB_ENGINE=mysql|percona`.

- `L` saves the interface language across sessions and updates.
- `S` shows sampled CPU use, memory and uptime per service, with journal entries for failed units.
- `D` reads and writes a temporary 128 MiB file after confirmation. The speed profile is only an estimate when the physical interface is unknown.
- `B` binds a domain to the primary portal. `10` opens Push&Pull diagnostics and settings.

## Primary portal domain

Point DNS at the server first. If you include `www`, configure its DNS too. Allow HTTP-01 requests on port 80 to reach the server. In `B`, select the names for the certificate. The wizard reuses `bx-site`, checks origin and public HTTPS and rolls back configuration changes if validation fails. Browsers subscribe on `/bitrix/subws/`, mobile clients use `/bitrix/sub/` and PHP publishes locally on `127.0.0.1:8895/bitrix/pub/`. The wizard also updates `ServerName`/`ServerAlias` in the Apache `bx-site` vhost, so the primary domain keeps working after other sites are created. When a site certificate is issued, its paths are written to `/etc/nginx/ssl_conf/ssl_<domain>.conf`; the site Nginx template includes this file and Push&Pull uses it as well. An existing `ssl_conf` file is not overwritten when a site is created. `/.well-known/acme-challenge/` requests on port 80 are not redirected to HTTPS, so issuance and renewal work with redirect enabled. Nginx listens on ports 80 and 443 over both IPv4 and IPv6, so a domain with an AAAA record is also reachable over IPv6.

Manual `U` and `update_menu` also refuse to install a version older than the installed one. Reinstalling the same version is allowed. The version check uses the GitHub API with an uncached raw fallback. If another session updates the files, returning to the main menu opens the newer installed version.

## Installation logs

The installer prints the path to its `/root/bitrixvm-install.*` directory at startup. The terminal shows stages and recognized errors as they arrive.

- `success.log` — Stages, successful tasks and final checks.
- `attention.log` — Errors, warnings and Ansible skips with the task name.
- `full.log` — The complete APT, Ansible and script output for context.

If the installation stops, start with `attention.log` and check the surrounding output in `full.log`. A skipped conditional task is normal. Only root can access the directory. The generated password is shown separately in the terminal at the end.

Menu operations using Ansible (including site creation, SSL issuance, portal binding and add-on management) display progress, the outcome, errors and result messages. Every operation stores its complete output in a separate `/root/bitrixvm-menu.XXXXXX` directory with `full.log`, `success.log` and `attention.log`. The path is displayed before execution. Details of skipped conditional tasks are available in `attention.log`. Only root can access the directory.

## CMS and Bitrix24 applications

Menu item `8` shows the status of each add-on. Use `8 → 6` for CMS applications and `8 → 7` for Bitrix24. Both groups use Pandoc and one PDF converter, either wkhtmltopdf or WeasyPrint. The Bitrix24 group also installs Tesseract and its Russian OCR language package.

Installation keeps the PDF converter already selected and verifies the packages through `dpkg`. Removing the Bitrix24 group keeps the shared packages. The CMS action can remove shared packages once the Bitrix24-specific packages have been removed. The installer checks the APT removal plan first.

## File conversion server

Menu `8 → 2 → 1` installs LibreOffice, RabbitMQ, FFmpeg and PHP AMQP. The worker requires an installed Bitrix core and both `transformer` and `transformercontroller`. If the files are missing, the dashboard shows `awaiting Bitrix`. After installing or restoring the portal it shows `awaiting setup`. Repeat `8 → 2 → 1` for the same site to configure the portal and start the worker. When `active`, test a small file conversion in the portal. If a configured worker fails to start, check `systemctl status transformer` and `journalctl -u transformer`.

## Firewall management

The full-width firewall panel below the dashboard shows the local IPv4/IPv6 input rules: `+` allowed, `-` closed, `?` unknown. The initial installation permits SSH `22/tcp`, limited ICMP/ICMPv6, HTTP `80/tcp` and HTTPS `443/tcp`, loopback and established/related connections. Other inbound ports are closed. Updating the menu preserves existing rules. A permitted port does not indicate a listening service or availability through the provider firewall.

Shared CMS / Bitrix24 ports are 22, 80 and 443/tcp plus ping. Additional Bitrix24 ports: 5222/5223 (legacy XMPP), 8890/8891 (NTLM), 8893/8894 (legacy direct Push), 8895 (local publishing), 8010–8015 (Push subscription) and 9010–9011/tcp (Push publishing). Keep publishing/back-end ports closed publicly; clustered access requires a trusted network. System/local ports: 19999/tcp (optional Netdata), 67/68/udp (DHCP), 137/138/udp and 139/445/tcp (NetBIOS/SMB), 5353/1900/udp (mDNS/SSDP). The latter local-network ports should remain closed publicly. Netdata uses HTTPS `/netdata/` by default; its direct port is managed separately and its removal preserves manually selected rules.

Use **Server → F**. Enter a port number to toggle it immediately; 80 and 443 require confirmation with an explanation. SSH and ping are read-only, and 0 returns to the main menu. Opening permits all source addresses. The helper validates, backs up and updates selected input rules and `/etc/nftables.conf`. Backups are under `/root/backup_vm_menu/firewall.*`. Nonstandard input chains or a mismatch between live and persistent allowed ports prevent changes. Verify with `nft list chain inet filter input`, `nft -c -f /etc/nftables.conf` and `systemctl is-active nftables`.

# **Support, Localization, and Suggestions**
If you have questions or suggestions, join:
[**Telegram Support Chat**](https://t.me/CheapBitrix)
