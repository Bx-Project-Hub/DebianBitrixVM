# Debian BitrixVM

[RU](README.md) · **EN** · [UK](README_uk.md) · [KZ](README_kz.md) · [AZ](README_az.md) · [UZ](README_uz.md) · [TM](README_tm.md) · [TJ](README_tj.md) · [KA](README_ka.md)

## Installation

Debian BitrixVM sets up a Bitrix environment on Debian 12 or 13 (amd64) with Nginx, Apache, PHP 8.3 by default, Redis and Push&Pull. Choose Oracle MySQL 8.4 LTS or Percona Server for MySQL 8.4 LTS during installation.

Run as root on a dedicated system. The installer upgrades packages and changes system configuration. Verify your backup before running it on a server with existing data. Install Git using Debian’s package manager first.

```bash
git clone https://github.com/Bx-Project-Hub/DebianBitrixVM.git
cd DebianBitrixVM
bash tools/checksums.sh --check
bash install_full_environment.sh
```

Choose Russian, English or automatic language selection for the menus and prompts. Setting the system locale to `ru_RU.UTF-8` is a separate choice. For unattended installation, set `INSTALL_MENU_LANG=ru|en|auto` and `DB_ENGINE=mysql|percona`.

## Menu and updates

```bash
/root/menu.sh
update_menu
```

The menu opens automatically in interactive SSH sessions. Use `U` to update or `C` to toggle daily updates. The updater verifies checksums and backs up the old menu in `/root/backup_vm_menu`.

- `L` saves the interface language across sessions and updates.
- `S` shows sampled CPU use, memory and uptime per service, with journal entries for failed units.
- `D` reads and writes a temporary 128 MiB file after confirmation. The speed profile is only an estimate when the physical interface is unknown.
- `B` binds a domain to the primary portal. `10` opens Push&Pull diagnostics and settings.

## Primary portal domain

Point DNS at the server first. If you include `www`, configure its DNS too. Allow HTTP-01 requests on port 80 to reach the server. In `B`, select the names for the certificate. The wizard reuses `bx-site`, checks origin and public HTTPS and rolls back configuration changes if validation fails. Browsers subscribe on `/bitrix/subws/`, mobile clients use `/bitrix/sub/` and PHP publishes locally on `127.0.0.1:8895/bitrix/pub/`.

## Sites and maintenance

Create a `full` site with its own core and database or a `link` site with a shared core. Back up files and data before deleting a site. The menu also manages PHP, HTTPS, SMTP and add-ons, including PostgreSQL, Sphinx, Netdata, memcached and file conversion. Deploy `restore.php` for the duration of a restore and remove it afterwards.

Run `bash tools/checksums.sh --check` in the repository to verify the manifests.

## Installation logs

The installer prints the path to its `/root/bitrixvm-install.*` directory at startup. The terminal shows stages and recognized errors as they arrive.

- `success.log` — Stages, successful tasks and final checks.
- `attention.log` — Errors, warnings and Ansible skips with the task name.
- `full.log` — The complete APT, Ansible and script output for context.

If the installation stops, start with `attention.log` and check the surrounding output in `full.log`. A skipped conditional task is normal. Only root can access the directory. The generated password is shown separately in the terminal at the end.

## CMS and Bitrix24 applications

Menu item `8` shows the status of each add-on. Use `8 → 6` for CMS applications and `8 → 7` for Bitrix24. Both groups use Pandoc and one PDF converter, either wkhtmltopdf or WeasyPrint. The Bitrix24 group also installs Tesseract and its Russian OCR language package.

Installation keeps the PDF converter already selected and verifies the packages through `dpkg`. Removing the Bitrix24 group keeps the shared packages. The CMS action can remove shared packages once the Bitrix24-specific packages have been removed. The installer checks the APT removal plan first.
