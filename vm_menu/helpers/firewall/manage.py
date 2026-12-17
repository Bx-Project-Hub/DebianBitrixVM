#!/usr/bin/env python3
"""Manage individual incoming ports in the standard Debian BitrixVM nftables input chain."""

import argparse
import fcntl
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
from dataclasses import dataclass

CONFIG = Path('/etc/nftables.conf')
BACKUPS = Path('/root/backup_vm_menu')
LOCK = Path('/run/lock/bitrixvm-firewall.lock')
CHAIN = 'inet filter input'

# Numbering is stable and independent of the current firewall state.
CATALOG = [
    ('-', 'cms', '22/tcp', 'ssh'),
    ('-', 'cms', 'ping', 'ping'),
    ('1', 'cms', '80/tcp', 'http'),
    ('2', 'cms', '443/tcp', 'https'),
    ('3', 'b24', '5222/tcp', 'xmpp'),
    ('4', 'b24', '5223/tcp', 'xmpp_tls'),
    ('5', 'b24', '8890/tcp', 'ntlm'),
    ('6', 'b24', '8891/tcp', 'ntlm_tls'),
    ('7', 'b24', '8893/tcp', 'push_http'),
    ('8', 'b24', '8894/tcp', 'push_https'),
    ('9', 'b24', '8895/tcp', 'push_local'),
    *[(str(10 + n), 'b24', f'{8010 + n}/tcp', 'push_sub') for n in range(6)],
    ('16', 'b24', '9010/tcp', 'push_pub'),
    ('17', 'b24', '9011/tcp', 'push_pub'),
    ('18', 'other', '19999/tcp', 'netdata'),
    ('19', 'other', '67/udp', 'dhcp_server'),
    ('20', 'other', '68/udp', 'dhcp_client'),
    ('21', 'other', '137/udp', 'netbios'),
    ('22', 'other', '138/udp', 'netbios'),
    ('23', 'other', '139/tcp', 'netbios'),
    ('24', 'other', '445/tcp', 'smb'),
    ('25', 'other', '5353/udp', 'mdns'),
    ('26', 'other', '1900/udp', 'ssdp'),
]
BASELINE = ('loopback', 'invalid', 'icmp4', 'icmp6', 'established')
PORT_RULE = re.compile(r'^(?P<indent>\s*)(?P<proto>tcp|udp) dport\s+(?P<ports>\d+(?:-\d+)?|\{[\d,\s-]+\})\s+accept(?P<comment>\s+comment\s+"(?:[^"\\]|\\.)*")?\s*$')


class FirewallError(RuntimeError):
    pass


@dataclass
class PortRule:
    protocol: str
    ports: set[int]
    comment: str = ''
    handle: int = 0
    line: int = 0
    indent: str = ''


def run_nft(*args, data=None):
    result = subprocess.run(['/usr/sbin/nft', *args], input=data, text=True, capture_output=True, check=False)
    if result.returncode:
        raise FirewallError(result.stderr.strip() or f'nft exited with {result.returncode}')
    return result.stdout


def decode_ports(value):
    if isinstance(value, int) and 1 <= value <= 65535:
        return {value}
    if isinstance(value, dict) and 'set' in value:
        return set().union(*(decode_ports(item) for item in value['set']))
    if isinstance(value, dict) and 'range' in value:
        first, last = value['range']
        if 1 <= first <= last <= 65535:
            return set(range(first, last + 1))
    raise FirewallError('Unsupported port expression')


def port_text(ports):
    ranges = []
    for port in sorted(ports):
        if ranges and port == ranges[-1][1] + 1:
            ranges[-1][1] = port
        else:
            ranges.append([port, port])
    parts = [str(first) if first == last else f'{first}-{last}' for first, last in ranges]
    return parts[0] if len(parts) == 1 else '{ ' + ', '.join(parts) + ' }'


def rule_text(rule, ports):
    return f'{rule.protocol} dport {port_text(ports)} accept{rule.comment}'


def classify_live(rule):
    expr = rule['expr']
    match = expr[0].get('match', {}) if expr else {}
    left, right = match.get('left'), match.get('right')
    if match.get('op') not in ('==', 'in'):
        raise FirewallError('Unsupported input rule')
    if len(expr) == 2 and 'accept' in expr[-1]:
        if left in ({'meta': {'key': 'iif'}}, {'meta': {'key': 'iifname'}}) and right == 'lo':
            return 'loopback'
        if (left == {'ct': {'key': 'state'}} and isinstance(right, dict) and
                set(right.get('set', [])) == {'established', 'related'}):
            return 'established'
        for protocol in ('tcp', 'udp'):
            if left == {'payload': {'protocol': protocol, 'field': 'dport'}}:
                comment = ' comment ' + json.dumps(rule['comment'], ensure_ascii=False) if rule.get('comment') else ''
                return PortRule(protocol, decode_ports(right), comment, rule['handle'])
    if len(expr) == 2 and 'drop' in expr[-1] and left == {'ct': {'key': 'state'}} and right == 'invalid':
        return 'invalid'
    if len(expr) == 3 and 'limit' in expr[1] and 'accept' in expr[-1]:
        if left == {'payload': {'protocol': 'ip', 'field': 'protocol'}} and right in ('icmp', 1):
            return 'icmp4'
        if left == {'payload': {'protocol': 'ip6', 'field': 'nexthdr'}} and right in ('ipv6-icmp', 58):
            return 'icmp6'
    raise FirewallError('Unsupported input rule; inspect nft list ruleset')


def live_rules():
    entries = json.loads(run_nft('-j', 'list', 'ruleset'))['nftables']
    inputs = [entry['chain'] for entry in entries if 'chain' in entry and entry['chain'].get('hook') == 'input'
              and entry['chain'].get('family') in ('inet', 'ip', 'ip6')]
    if len(inputs) != 1 or any(inputs[0].get(key) != value for key, value in
                               {'family': 'inet', 'table': 'filter', 'name': 'input', 'type': 'filter', 'policy': 'drop'}.items()):
        raise FirewallError('Expected one standard inet filter input chain with policy drop')
    rules = [classify_live(entry['rule']) for entry in entries if 'rule' in entry and
             (entry['rule']['family'], entry['rule']['table'], entry['rule']['chain']) == ('inet', 'filter', 'input')]
    if tuple(rules[:5]) != BASELINE or not all(isinstance(rule, PortRule) for rule in rules[5:]):
        raise FirewallError('Input chain differs from the standard BitrixVM rules')
    return rules[5:]


def classify_config(line, number):
    text = line.strip()
    if not text or text.startswith('#'):
        return None
    if re.fullmatch(r'type filter hook input priority (?:0|filter); policy drop;', text):
        return 'policy'
    match = PORT_RULE.fullmatch(line)
    if match:
        ports = set()
        for item in match['ports'].strip('{} ').split(','):
            bounds = item.strip().split('-')
            value = int(bounds[0]) if len(bounds) == 1 else {'range': [int(bounds[0]), int(bounds[1])]}
            ports.update(decode_ports(value))
        return PortRule(match['proto'], ports, match['comment'] or '', line=number, indent=match['indent'])
    baseline = {
        'loopback': r'iif(?:name)? "lo" accept',
        'invalid': r'ct state invalid drop',
        'icmp4': r'ip protocol (?:icmp|1) limit rate \d+/second(?: burst \d+ packets)? accept',
        'icmp6': r'ip6 nexthdr (?:ipv6-icmp|58) limit rate \d+/second(?: burst \d+ packets)? accept',
        'established': r'ct state \{\s*established\s*,\s*related\s*\} accept',
    }
    for kind, pattern in baseline.items():
        if re.fullmatch(pattern + r'(?:\s+comment\s+"(?:[^"\\]|\\.)*")?', text):
            return kind
    raise FirewallError('Unsupported persistent input rule; inspect /etc/nftables.conf')


def config_rules(text):
    lines = text.splitlines(keepends=True)
    table_start = [i for i, line in enumerate(lines) if line.strip() == 'table inet filter {']
    input_start = [i for i, line in enumerate(lines) if line.strip() == 'chain input {']
    if len(table_start) != 1 or len(input_start) != 1 or table_start[0] >= input_start[0]:
        raise FirewallError('Expected the standard input chain in /etc/nftables.conf')
    start = input_start[0] + 1
    end = next((i for i in range(start, len(lines)) if lines[i].strip() == '}'), None)
    if end is None:
        raise FirewallError('Incomplete persistent input chain')
    records = [classify_config(lines[i].rstrip('\r\n'), i) for i in range(start, end)]
    rules = [rule for rule in records if rule is not None]
    if tuple(rules[:6]) != ('policy', *BASELINE) or not all(isinstance(rule, PortRule) for rule in rules[6:]):
        raise FirewallError('Persistent input chain differs from the standard BitrixVM rules')
    return lines, end, rules[6:]


def allowed(rules):
    return {(rule.protocol, port) for rule in rules for port in rule.ports}


def changed_config(text, protocol, port, opening):
    lines, end, rules = config_rules(text)
    if opening:
        rule = PortRule(protocol, {port}, ' comment "bitrixvm-firewall"')
        lines.insert(end, '        ' + rule_text(rule, rule.ports) + '\n')
    else:
        for rule in rules:
            if rule.protocol == protocol and port in rule.ports:
                remaining = rule.ports - {port}
                lines[rule.line] = rule.indent + rule_text(rule, remaining) + '\n' if remaining else ''
    return ''.join(lines)


def live_commands(rules, protocol, port, opening):
    if opening:
        rule = PortRule(protocol, {port}, ' comment "bitrixvm-firewall"')
        return f'add rule {CHAIN} {rule_text(rule, rule.ports)}\n'
    commands = []
    for rule in rules:
        if rule.protocol == protocol and port in rule.ports:
            remaining = rule.ports - {port}
            if remaining:
                commands.append(f'replace rule {CHAIN} handle {rule.handle} {rule_text(rule, remaining)}')
            else:
                commands.append(f'delete rule {CHAIN} handle {rule.handle}')
    return '\n'.join(commands) + '\n'


def write_candidate(text, original):
    fd, filename = tempfile.mkstemp(prefix='.bitrixvm-nft.', dir=CONFIG.parent)
    path = Path(filename)
    try:
        with os.fdopen(fd, 'w') as stream:
            os.fchmod(stream.fileno(), original.st_mode & 0o777)
            os.fchown(stream.fileno(), original.st_uid, original.st_gid)
            stream.write(text)
            stream.flush()
            os.fsync(stream.fileno())
    except BaseException:
        path.unlink(missing_ok=True)
        raise
    return path


def change(identifier, desired, expected):
    entry = next((item for item in CATALOG if item[0] == identifier and item[0] != '-'), None)
    if entry is None:
        raise FirewallError('This entry is read-only or invalid')
    port_text_value, protocol = entry[2].split('/')
    port = int(port_text_value)
    if not CONFIG.is_file() or CONFIG.is_symlink():
        raise FirewallError('Expected a regular /etc/nftables.conf')
    # The helper is serialized across menu processes; the live/config comparison also detects drift.
    with LOCK.open('a') as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        original = CONFIG.stat()
        old_text = CONFIG.read_text()
        rules = live_rules()
        old_ports = allowed(rules)
        _, _, persistent_rules = config_rules(old_text)
        if old_ports != allowed(persistent_rules):
            raise FirewallError('Live and persistent input ports differ; synchronize them before changing the firewall')
        if ('tcp', 22) not in old_ports:
            raise FirewallError('The standard SSH rule is missing; changes refused')
        current = 'open' if (protocol, port) in old_ports else 'closed'
        if current != expected:
            raise FirewallError('Firewall state changed; refresh the menu')
        if desired == current:
            return
        # Protect additional SSH ports configured by the administrator as well.
        if protocol == 'tcp' and desired == 'closed':
            sshd = subprocess.run(['/usr/sbin/sshd', '-T'], text=True, capture_output=True, check=False)
            if sshd.returncode or f'port {port}' in sshd.stdout.splitlines():
                raise FirewallError('Cannot safely close an SSH port or verify the SSH configuration')
        opening = desired == 'open'
        new_text = changed_config(old_text, protocol, port, opening)
        expected_ports = (old_ports | {(protocol, port)}) if opening else (old_ports - {(protocol, port)})
        if allowed(config_rules(new_text)[2]) != expected_ports:
            raise FirewallError('Candidate port validation failed')
        commands = live_commands(rules, protocol, port, opening)
        candidate = write_candidate(new_text, original)
        backup = None
        live_applied = False
        try:
            run_nft('-c', '-f', str(candidate))
            run_nft('-c', '-f', '-', data=commands)
            BACKUPS.mkdir(mode=0o700, parents=True, exist_ok=True)
            backup = Path(tempfile.mkdtemp(prefix='firewall.', dir=BACKUPS))
            shutil.copy2(CONFIG, backup / 'nftables.conf')
            (backup / 'ruleset.nft').write_text('flush ruleset\n' + run_nft('list', 'ruleset'))
            if (backup / 'nftables.conf').read_text() != old_text:
                raise FirewallError('Firewall backup verification failed')
            run_nft('-c', '-f', str(backup / 'ruleset.nft'))
            # Recheck the file and kernel rules before applying a targeted atomic batch.
            if CONFIG.read_text() != old_text or live_rules() != rules:
                raise FirewallError('Firewall changed while preparing the operation; retry')
            run_nft('-f', '-', data=commands)
            live_applied = True
            if allowed(live_rules()) != expected_ports:
                raise FirewallError('Live port verification failed')
            os.replace(candidate, CONFIG)
            directory_fd = os.open(CONFIG.parent, os.O_RDONLY | os.O_DIRECTORY)
            try:
                os.fsync(directory_fd)
            finally:
                os.close(directory_fd)
            if CONFIG.read_text() != new_text:
                raise FirewallError('Persistent port verification failed')
        except BaseException:
            if live_applied:
                try:
                    current_rules = live_rules()
                    if ((protocol, port) in allowed(current_rules)) != ((protocol, port) in old_ports):
                        run_nft('-f', '-', data=live_commands(current_rules, protocol, port, not opening))
                    if CONFIG.read_text() == new_text:
                        os.replace(write_candidate(old_text, original), CONFIG)
                except Exception as rollback_error:
                    print(f'Rollback failed: {rollback_error}. Backup: {backup}', file=sys.stderr)
            raise
        finally:
            candidate.unlink(missing_ok=True)
        print(backup)


def list_ports():
    try:
        ports = allowed(live_rules())
    except (FirewallError, OSError, ValueError, KeyError) as error:
        print(str(error), file=sys.stderr)
        ports = None
    for identifier, group, label, recommendation in CATALOG:
        state = 'unknown'
        if ports is not None:
            if label == 'ping':
                state = 'open'
            else:
                number, protocol = label.split('/')
                state = 'open' if (protocol, int(number)) in ports else 'closed'
        print('\t'.join((identifier, group, label, state, recommendation)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest='command', required=True)
    commands.add_parser('list')
    update = commands.add_parser('set')
    update.add_argument('identifier')
    update.add_argument('desired', choices=('open', 'closed'))
    update.add_argument('expected', choices=('open', 'closed'))
    args = parser.parse_args()
    try:
        if args.command == 'list':
            list_ports()
        else:
            if os.geteuid() != 0:
                raise FirewallError('Root access is required')
            change(args.identifier, args.desired, args.expected)
    except (FirewallError, OSError, ValueError, KeyError) as error:
        print(str(error), file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
