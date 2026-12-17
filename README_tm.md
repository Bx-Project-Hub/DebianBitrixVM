# **Baş menyu**

**Dil:** [RU](README.md) · [EN](README_en.md) · [UK](README_uk.md) · [KZ](README_kz.md) · [AZ](README_az.md) · [UZ](README_uz.md) · **TM** · [TJ](README_tj.md) · [KA](README_ka.md)

![Baş menyu](images/main_menu_en.png)

# **Maglumat**
Bitrix gurşawyny dolandyrmak üçin menyu, **Debian 12 / Debian 13** üçin uýgunlaşdyrylan. Esasy maksat — Debian 13 (trixie): taslama häzirki zaman Debian maşynlarynda CentOS 9 gurşawyny çalyşýar.
Gurşaw **1C-Bitrix resmi resminamalary** esasynda ýygnaldy — [«Debian 13 üçin gurşawy sazlamak»](https://dev.1c-bitrix.ru/learning/course/index.php?COURSE_ID=32) kursy (paketler, Nginx, PHP, Apache, MySQL/MariaDB, PostgreSQL, Redis, push-server) — we Bitrix önümleriniň resmi ulgam talaplaryna laýyk. Awtomatlaşdyrma **standart Ansible shemasy** boýunça guruldy (`playbooks/` + `roles/`: `defaults`, `vars`, `tasks`, `meta`).

---

## Gurnamanyň tapgyrlary

Esasy gurnaýjy platformany we manifestleri barlaýar, deslapky sazlamany ýerine ýetirýär, soňra poçta örtügi we esasy saýt üçin Ansible pleýbuklaryny ulanýar. Doly gurnama täze gurşaw üçin niýetlenýär. Bar bolan menýuny `update_menu` arkaly täzeläň.

| Debian | Oracle MySQL (`DB_ENGINE=mysql`) | Percona (`DB_ENGINE=percona`) |
| --- | --- | --- |
| 12 (bookworm) | 8.0 | 8.4 LTS |
| 13 (trixie) | 8.4 LTS | 8.4 LTS |

[Gurnama, täzeleme we pleýbuklaryň kartasy (rus dilinde)](docs/ORCHESTRATION.md)


# **Gurşawyň mümkinçilikleri**
- Ähli zerur komponentleriň doly awtomatiki gurnalmagy:
  **Ansible, PHP 8.3 (öňden kesgitlenen), MySQL, Nginx, Apache, Redis, Push & Pull serveri.**
- **Maglumatlar bazasynyň hereketlendirijisini saýlamak: Oracle MySQL ýa-da Percona Server 8.4 LTS** (`DB_ENGINE` üýtgeýjisi).
- **Kompozit goldawy**.
- Statik faýllaryň **Brotli arkaly berilmegi**.
- Standart konfigurasiýalary üýtgetmän **özboluşly Nginx konfigurasiýalaryny ulanmak** mümkinçiligi.
- **Sphinx bilen doly tekst gözlegini** goldamak.
- **Resminamalary öwürmek hyzmatyny (`LibreOffice`, `ImageMagick`) gurnamak we sazlamak** mümkinçiligi.
- **Netdata-y gurnamak we gözegçilik etmek** mümkinçiligi.
- Menýudan **nftables faýerwolyny dolandyrmak**: CMS we Bitrix24 giriş portlarynyň ýagdaýy, kadalary saklamak we SSH goragy.

---

# **Menyu mümkinçilikleri**
- Saýt sanawyny görkezmek.
- Saýtlary **ýadrosy we simboliki baglanyşyk görnüşinde** döretmek we ýok etmek.
- Ýadro tertibinde saýt döredilende agentleri **CRON-a** awtomatiki geçirmek.
- **Let’s Encrypt SSL şahadatnamalaryny** bermek.
- **HTTP → HTTPS ugrukdyryşyny dolandyrmak**.
- **PHP wersiýalaryny üýtgetmek**.
- **SMTP sazlamak** (jemi ýa-da her bir saýt üçin aýratyn).
- **Serweri täzeden işletmek, täzeläp we öçürmek**.
- Täze menýu wersiýasynyň çykmagy barada habarnama bermek.
- **Birinji buýruk bilen menýuny täzeläň**:
  ```bash
  update_menu
  ```
- **Iki interfeýs dili — rus we iňlis** — ulgam lokalyna görä awtomatik saýlanýar (`ru_*` → rus dili, beýlekiler → iňlis dili); `BS_MENU_LANG` üýtgeýjisi bilen mejbury bellemek bolýar.
- **Bitrix üçin PostgreSQL** — goşmaçalar menýusyndan gurmak we aýyrmak, `postgresql.conf` presetleri RAM göwrümine görä saýlanýar.

---

# **Gurnama**
### ⚠ **Möhüm:** Menýuny **diňe root ulanyjy hökmünde** gurnamagy we ulanmagy maslahat berýäris.

#### **Debian 12 / Debian 13 üçin doly gurşaw gurnamak**
##### `CURL` arkaly gurnama
```bash
apt install -y curl wget && bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)
```
##### `WGET` arkaly gurnama
```bash
apt install -y curl wget && bash <(wget -qO- https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)
```

---

## Maglumatlar bazasynyň hereketlendirijisini saýlamak: MySQL ýa-da Percona Server
Gurnaýjy **Oracle MySQL** ýa-da **Percona Server for MySQL 8.4 LTS** saýlamaga mümkinçilik berýär. Ikisi hem birmeňzeş hyzmaty (`mysql.service`), konfigurasiýa papkasyny (`/etc/mysql/conf.d/99-bitrix.cnf`) we autentifikasiýa tertibini (`mysql_native_password`) ulanýar, şonuň üçin Bitrix iki ýagdaýda-da deň işleýär.

```bash
# Interaktiw saýlaw (deslapky — MySQL)
bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)

# Percona Server 8.4 LTS, soragsyz
DB_ENGINE=percona bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh) </dev/null

# Oracle MySQL, soragsyz
DB_ENGINE=mysql bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh) </dev/null
```


## RAM göwrümine görä MySQL/Percona konfigurasiýa presetleri

Gurnama wagtynda maglumatlar bazasynyň parametrleri operatiw ýadyň göwrümine görä awtomatik saýlanýar (`MemTotal`, `/proc/meminfo`).

| RAM, GB | Bufer howzy | Temp tablisalar | Redo žurnaly | Log buferi |
|-----|-----|-----|-----|-----|
| <3 | 768M | 64M | 512M | 32M |
| 3&#8209;6 | 1536M | 96M | 768M | 64M |
| 6&#8209;12 | 3072M | 128M | 1G | 96M |
| 12&#8209;24 | 6144M | 128M | 2G | 128M |
| 24&#8209;48 | 12288M | 256M | 4G | 256M |
| ≥48 | 24576M | 256M | 8G | 256M |

| RAM, GB | Baglanyşyklar | Tablisa keşi | Akym keşi | IO |
|-----|-----|-----|-----|-----|
| <3 | 40 | 2000 | 64 | 400&nbsp;/&nbsp;800 |
| 3&#8209;6 | 60 | 4000 | 96 | 600&nbsp;/&nbsp;1200 |
| 6&#8209;12 | 80 | 8000 | 128 | 1000&nbsp;/&nbsp;2000 |
| 12&#8209;24 | 85 | 14336 | 128 | 2000&nbsp;/&nbsp;4000 |
| 24&#8209;48 | 200 | 20000 | 256 | 3000&nbsp;/&nbsp;6000 |
| ≥48 | 300 | 32768 | 256 | 4000&nbsp;/&nbsp;8000 |

Preset ilkinji laýyk çäge görä saýlanýar; üýtgeýji bilen mejbury bellemek bolýar:

```bash
MYSQL_PRESET=8g DB_ENGINE=percona bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)
```

Rugsat berilýän bahalar: `2g`, `4g`, `8g`, `16g`, `32g`, `64g` (deslapky — `auto`). Parametrler `/etc/mysql/conf.d/10-bitrix-memory.cnf` faýlyna ýazylýar.

## Bitrix portaly üçin PostgreSQL

Menýudan gurnalýar: `8` → «Goşmaça komponentler» → `4`. MySQL işlemegini dowam edýär — MBD saýlawy portal gurnalanda amala aşyrylýar.

| RAM, GB | Bufer howzy | Meýilleşdiriji keşi | work_mem | Hyzmat |
|---|---|---|---|---|
| <3 | 512MB | 1536MB | 4MB | 128MB |
| 3&#8209;6 | 1GB | 3GB | 6MB | 256MB |
| 6&#8209;12 | 2GB | 6GB | 8MB | 512MB |
| 12&#8209;24 | 4GB | 12GB | 12MB | 1GB |
| 24&#8209;48 | 8GB | 24GB | 16MB | 1GB |
| ≥48 | 16GB | 48GB | 24MB | 2GB |

| RAM, GB | Baglanyşyklar | WAL buferi | Temp buferi |
|---|---|---|---|
| <3 | 40 | 16MB | 8MB |
| 3&#8209;6 | 60 | 16MB | 8MB |
| 6&#8209;12 | 80 | 16MB | 16MB |
| 12&#8209;24 | 85 | 16MB | 24MB |
| 24&#8209;48 | 200 | 16MB | 32MB |
| ≥48 | 300 | 16MB | 48MB |

Parametrleriň doly atlary: bufer howzy — `shared_buffers`, meýilleşdiriji keşi — `effective_cache_size`, hyzmat — `maintenance_work_mem`, baglanyşyklar — `max_connections`, WAL buferi — `wal_buffers`, temp buferi — `temp_buffers`.

Awtomatik döredilýär: `bitrix` bazasy (`LC_CTYPE='C.UTF-8' TEMPLATE template0`), `bitrix` ulanyjysy, `public` shemasyna `GRANT CREATE`, `pgcrypto` giňeltmesi, `pg_hba.conf`-da parol autentifikasiýasy.

Preset ilkinji laýyk çäge görä saýlanýar; mejbury — `config.sh`-daky `BS_POSTGRES_PRESET`.

## Içine alnan baglylyklar (`vendor/`)

Öňler daşarky saýtlardan ýüklenýän zatlaryň ählisi repozitoriýada — `vendor/`: nginx gzip/zstd
modullary (Debian-da ýok), push&pull serweri, Bitrix-iň PHP/Nginx/Apache konfigurasiýalary,
Bitrix gurnama skriptleri, Netdata gurnama skripti we repozitoriýa açarlary. Gurnaýjy `vendor`
katalogy `/root/vm_menu/vendor`-a göçürýär, `vendor/CHECKSUMS.sha256` barlaýar we faýllary şol ýerden
alýar; tor diňe ýerli nusga ýok bolanda ulanylýar. Täzelemek — `tools/vendor-fetch.sh`,
barlamak — `tools/vendor-fetch.sh --check`. Debian, deb.sury.org, MySQL/Percona we Netdata
repozitoriýalary bilgeşleýin daşarky galýar: olar paket we howpsuzlyk täzelenmeleriniň çeşmesi,
içine alnan nusgalar derrew könelerdi.

### restore.php skripti — diňe haýyş boýunça

`restore.php` серверде ätiýaçlyk nusganyň arhiwini açýar, şonuň üçin ony saýtyň katalogunda
hemişelik saklamak howply. `bitrixsetup.php`-dan tapawutlylykda ol `vendor/`-da **saklanmaýar**,
saýt döredilende **göçürilmeýär** we diňe menýudan haýyş boýunça (`8` → `5` → `1`) resmi
salgydan `https://www.1c-bitrix.ru/download/files/scripts/restore.php` ýerleşdirilýär
(eýesi — saýtyň ulanyjysy, hukuklar `0640`). Portal dikeldilenden soň skript pozulmaly
(`8` → `5` → `2`). Muny `manage_restore_script` roly (`PLACE` / `REMOVE`) we
`manage_restore_script.yaml` pleýbuky ýerine ýetirýär.

Täze saýtyň sahypasy (`index.html`) `site_full_tpl/index.j2` şablonyndan döredilýär:
gurnama ädimleri we master düwmesi; `restore.php` sahypasyna salgylanma ýok — diňe skripti
menýudan ýerleşdirmek we dikeldişden soň pozmak barada ýatlatma.

Resmi çeşmeler: push&pull serweri — `https://repo.bitrix24.tech/vm/push-server-0.4.0.tgz`,
PHP/Nginx/Apache konfigurasiýalary — `https://dev.1c-bitrix.ru/docs/chm_files/debian.zip`,
gurnaýjy — `https://www.1c-bitrix.ru/download/scripts/bitrixsetup.php`.

### Bütewiligi barlamak (SHA256)

Her skriptiň, konfigurasiýanyň we paketiň barlag jemi bar. Manifestler repozitoriýada:
`CHECKSUMS.sha256` (kök: gurnaýjy, täzeleýji, `tools/`, `repositories/`),
`vm_menu/CHECKSUMS.sha256` (ählı menýu: `menu.sh`, `bash_scripts/`, `ansible/` pleýbuklary we
rollary, şablonlar we konfigurasiýalar) we `vendor/CHECKSUMS.sha256` (içine alnan paketler we
faýllar).

Barlaglar awtomatik ýerine ýetirilýär: gurnama wagtynda (ähli manifestler boýunça `sha256sum -c`,
nädogrylyk gurnamany togtadýar), menýuny täzelände (ýüklenen menýu işleýän nusgany çalyşmazdan
öň barlanýar), içine alnan nginx `.deb` paketlerini gurmazdan öň we `vendor_get` içinde islendik
içine alnan faýl ulanylmazdan öň. Manifestleri täzeden hasaplamak —
`tools/checksums.sh --update`, barlamak — `tools/checksums.sh --check`.

---

# **Menýuny täzeläň**
Täze wersiýa çykan bolsa, ony **bir buýruk bilen täzeläň**:
```bash
update_menu
```
Menýuny `CURL` ýa-da `WGET` arkaly el bilen hem täzeläp bolýar.
Täzelenende häzirki wersiýa **awtomatiki ätiýaçlyk nusgasynda saklanýar** `/root/backup_vm_menu/`.

#### **`CURL` arkaly täzelenme**
```bash
bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/update_menu.sh)
```
#### **`WGET` arkaly täzelenme**
```bash
bash <(wget -qO- https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/update_menu.sh)
```

---

# **Ulanyş**
Menýu **`/root/vm_menu`** atly katalogda ýerleşýär we **simboliki baglanyşyk** döredilýär:
- `/root/menu.sh` → `/root/vm_menu/menu.sh`

Menýuny şu buýruklar bilen işletmek bolýar:
```bash
./menu.sh   # /root katalogynda bolsaňyz
/root/menu.sh   # Islendik beýleki katalogdan işletmek üçin
```
Şeýle hem, menýunyň ýoly **awtomatiki `.profile` / `.bashrc`-e girizilýär**, şonuň üçin ol **SSH** birikdirilende derrew başlaýar.

---

# **Sazlamalar**
Menýu köp ugurdan sazlanmaga mümkinçilik berýär.
Ähli parametrleri şu faýlda üýtgedip bolýar:
```bash
/root/vm_menu/bash_scripts/config.sh
```
Asyl ýagdaýda ähli zat öňünden gurlan, ýöne gerek bolsa, gurşawy özüňize laýyklykda düzedip bilersiňiz.

### Interfeýs dili

Menyu iki dilli: rus we iňlis. Dil ulgam lokalyna görä awtomatik saýlanýar:
`ru_RU.UTF-8` (ýa-da islendik `ru_*`) — rus dili; beýleki islendik, şol sanda `tk_TM.UTF-8`
we `C.UTF-8` — iňlis dili.

Mejbury saýlaw — gurşaw üýtgeýjisi ýa-da `config.sh` faýlyndaky `BS_MENU_LANG` parametri:

```bash
BS_MENU_LANG=en /root/menu.sh   # rus lokalynyň serwerinde iňlis dili
BS_MENU_LANG=ru /root/menu.sh   # iňlis lokalynyň serwerinde rus dili
```

Interfeýsiň ähli setirleri bir faýlda saklanýar — `/root/vm_menu/bash_scripts/i18n.sh`
(`MSG_RU` we `MSG_EN` sözlükleri).

---

# **Täzelenmeler we täze aýratynlyklar**
Menýu awtomatiki **täze wersiýalar barada habar berýär**.
Ony şu buýruk bilen täzeläp bolýar:
```bash
update_menu
```
Eger menýu synaglaryňyz ýa-da üýtgetmeler sebäpli işlemese — **täzelenmegi işletseňiz**, ol **işleýän wersiýa gaýdyp geler**.

---

Menýu we soraglar üçin rus dilini, iňlis dilini ýa-da awtomatik saýlawy belläň. `ru_RU.UTF-8` ulgam lokaly aýratyn sazlanýar. Interaktiw däl gurnama üçin `INSTALL_MENU_LANG=ru|en|auto` we `DB_ENGINE=mysql|percona` üýtgeýänlerini düzüň.

- `L` menýunyň dilini indiki seanslar we täzelemeler üçin ýatda saklaýar.
- `S` hyzmatlaryň CPU ýüküni, operatiw ýadyny, iş wagtyny we näsaz hyzmatlaryň žurnalyny görkezýär.
- `D` tassyklamadan soň 128 MiB wagtlaýyn faýly ýazýar we okaýar. Interfeýs näbelli bolsa, tizlige esaslanýan netije çaklamadyr.
- `B` esasy portalyň domenini baglaýar, `10` Push&Pull barlaglaryny we sazlamalaryny açýar.

## Esasy portalyň domeni

Domeniň DNS ýazgylaryny, gerek bolsa `www` ýazgysyny şu serwere gönükdiriň. HTTP-01 soraglary 80-nji port arkaly serwere ýetmeli. `B` ussasynda sertifikata goşuljak atlary saýlaň. Ussa bar bolan `bx-site` saýtyny ulanýar, HTTPS-i göni we köpçülige açyk salgy arkaly barlaýar. Ýalňyşlyk ýüze çyksa, öňki sazlamalary dikeldýär. Brauzerler `/bitrix/subws/`, mobil müşderiler `/bitrix/sub/` arkaly abuna bolýarlar. PHP wakalary ýerli `127.0.0.1:8895/bitrix/pub/` salgysyna iberýär. Ussa şeýle hem `bx-site` üçin Apache sazlamasynda `ServerName`/`ServerAlias` bahalaryny täzeläýär, şonuň üçin beýleki saýtlar döredilenden soň esasy domen işlemegini dowam edýär. Saýt sertifikaty berleninde onuň ýollary `/etc/nginx/ssl_conf/ssl_<domen>.conf` faýlyna ýazylýar, 80-nji portdaky `/.well-known/acme-challenge/` soraglary bolsa HTTPS-e ugrukdyrylmaýar. Nginx 80 we 443 portlaryny IPv4 we IPv6 arkaly diňleýär, şonuň üçin AAAA ýazgysy bolan domen IPv6 arkaly hem elýeterlidir.

El bilen işledilýän `U` we `update_menu` gurnalan wersiýadan köne wersiýany bloklaýar. Şol bir wersiýany gaýtadan gurmak bolýar. Wersiýa barlagy GitHub API we köne keşsiz ätiýaçlyk raw soragyny ulanýar. Başga sessiýa faýllary täzeleýän bolsa, esasy menýua dolanylanda täze gurnalan wersiýa açylýar.

## Gurnama žurnallary

Gurnaýjy işe başlanda `/root/bitrixvm-install.*` bukjasynyň ýoluny görkezýär. Terminalda tapgyrlar we ýüze çykarylan ýalňyşlyklar şol bada görünýär.

- `success.log` — Tapgyrlar, üstünlikli tamamlanan işler we jemleýji barlaglar.
- `attention.log` — Ýalňyşlyklar, duýduryşlar we Ansible-yň geçiren işleriniň atlary.
- `full.log` — Ýagdaýy anyklamak üçin APT, Ansible we skriptleriň doly çykyşy.

Gurnama dursa, ilki `attention.log` faýlyny, soňra `full.log` faýlyndaky goňşy setirleri barlaň. Şertli işiň geçirilmegi adaty ýagdaý. Bukja diňe root üçin elýeterli. Ahyrky parol terminalda aýratyn görkezilýär.

Ansible arkaly ýerine ýetirilýän menýu amallary (saýt döretmek, SSL çykarmak, portaly baglamak we goşundylary dolandyrmak) tapgyrlary, jemini, ýalňyşlyklary we netije habarlaryny görkezýär. Her amalyň doly çykyşy `full.log`, `success.log` we `attention.log` faýllary bolan aýry `/root/bitrixvm-menu.XXXXXX` bukjasynda saklanýar. Ýol işe başlamazdan öň görkezilýär. Geçirilen şertli işleriň maglumatlary `attention.log` faýlynda elýeterlidir. Bukja diňe root üçin elýeterlidir.

## CMS we Bitrix24 programmalary

`8` bendi her goşundynyň ýagdaýyny görkezýär. CMS programmalary üçin `8 → 6`, Bitrix24 üçin `8 → 7` saýlaň. Iki topar hem Pandoc we bir PDF öwrüjisini, wkhtmltopdf ýa-da WeasyPrint ulanýar. Bitrix24 topary Tesseract-y we OCR üçin rus dili paketini hem gurýar.

Gurnama öň saýlanan PDF öwrüjisini saklaýar we paketleri `dpkg` arkaly barlaýar. Bitrix24 topary aýrylanda umumy paketler saklanýar. Bitrix24-e mahsus paketler aýrylandan soň umumy paketleri CMS arkaly aýryp bolýar. Ilki APT-niň aýyrmak meýilnamasy barlanýar.

## Faýllary öwürmek serweri

`8 → 2 → 1` bendi LibreOffice, RabbitMQ, FFmpeg we PHP AMQP paketlerini gurýar. Işçi üçin gurnalan Bitrix ýadrosy hem-de `transformer` we `transformercontroller` modullary gerek. Faýllar ýok bolsa, panel Bitrix-e garaşylýandygyny görkezýär. Portal gurlandan ýa-da dikeldilenden soň sazlama garaşylýar. Portaly sazlamak we işçini işletmek üçin şol bir saýtda `8 → 2 → 1` bendini gaýtalaň. `active` ýagdaýynda portalda kiçi faýly öwrüp barlaň. Sazlanan işçi başlamasa, `systemctl status transformer` we `journalctl -u transformer` buýruklaryny barlaň.

## Faýerwoly dolandyrmak

Dolandyryş panelleriniň aşagyndaky doly giňlikli bölüm IPv4/IPv6 giriş kadalaryny görkezýär: `+` açyk, `-` ýapyk, `?` näbelli. Täze gurnamada SSH `22/tcp`, çäklendirilen ICMP/ICMPv6, HTTP `80/tcp`, HTTPS `443/tcp`, loopback we established/related birikmeler rugsatlandyrylýar. Beýleki giriş portlary ýapyk. Menýu täzelenmesi bar bolan kadalary saklaýar. Açyk port hyzmatyň işleýändigini ýa-da prowaýder faýerwoly arkaly elýeterliligini tassyklamaýar.

CMS we Bitrix24 üçin umumy 22, 80, 443/tcp we ping. Bitrix24 goşmaça portlary: 5222/5223 (köne XMPP), 8890/8891 (NTLM), 8893/8894 (köne göni Push), 8895 (ýerli neşir), 8010–8015 (Push abuna), 9010–9011/tcp (Push neşir). Içerki portlary köpçülikleýin ýapyk saklaň, klaster üçin diňe ygtybarly tor ulanyň. Hyzmat portlary: 19999/tcp (islege görä Netdata), 67/68/udp (DHCP), 137/138/udp we 139/445/tcp (NetBIOS/SMB), 5353/1900/udp (mDNS/SSDP). Ýerli tor portlary köpçülikleýin giriş üçin ýapyk bolmaly. Netdata HTTPS `/netdata/` arkaly elýeterli, göni port aýratyn dolandyrylýar, aýyrmak saýlanan kadalary saklaýar.

**Serwer → F** bölüminde port belgisini girizip ýagdaýyny üýtgediň. 80 we 443 üçin düşündirişli tassyklama gerek, SSH we ping diňe görmek üçin, 0 esasy menýua gaýtarýar. Açmak ähli salgylara rugsat berýär. Kadalar barlanýar we `/etc/nftables.conf` faýlynda saklanýar, ätiýaçlyk nusgasy `/root/backup_vm_menu/firewall.*` içinde. Standart däl giriş zynjyry ýa-da işjeň we saklanan portlaryň tapawudy üýtgetmäni bloklaýar. Barlag: `nft list chain inet filter input`, `nft -c -f /etc/nftables.conf`, `systemctl is-active nftables`.

# **Goldaw, lokalizasiýa we teklipler**
Soraglaryňyz ýa-da teklipleriňiz bar bolsa, şu ýere goşulyň:
[**Telegram goldaw çaty**](https://t.me/CheapBitrix)
