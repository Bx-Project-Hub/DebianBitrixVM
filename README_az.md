# **Əsas menyu**

**Dil:** [RU](README.md) · [EN](README_en.md) · [UK](README_uk.md) · [KZ](README_kz.md) · **AZ** · [UZ](README_uz.md) · [TM](README_tm.md) · [TJ](README_tj.md) · [KA](README_ka.md)

![Əsas menyu](images/main_menu_en.png)

# **Məlumat**
Bitrix mühitinin idarə edilməsi üçün menyu, **Debian 12 / Debian 13** üçün uyğunlaşdırılıb. Əsas hədəf — Debian 13 (trixie): layihə müasir Debian maşınlarında CentOS 9 mühitini əvəz edir.
Mühit **1C-Bitrix rəsmi sənədləşməsinə** əsasən yığılıb — [«Debian 13 üçün mühitin quraşdırılması»](https://dev.1c-bitrix.ru/learning/course/index.php?COURSE_ID=32) kursu (paketlər, Nginx, PHP, Apache, MySQL/MariaDB, PostgreSQL, Redis, push-server) — və Bitrix məhsullarının rəsmi sistem tələblərinə uyğundur. Avtomatlaşdırma **standart Ansible sxemi** ilə qurulub (`playbooks/` + `roles/`: `defaults`, `vars`, `tasks`, `meta`).

---

## Quraşdırmanın gedişi

Əsas quraşdırıcı platformanı və manifestləri yoxlayır, ilkin sazlamanı həyata keçirir, sonra poçt örtüyü və əsas sayt üçün Ansible pleybuklarını işə salır. Tam quraşdırıcı yeni mühit üçündür. Mövcud menyunu `update_menu` ilə yeniləyin.

| Debian | Oracle MySQL (`DB_ENGINE=mysql`) | Percona (`DB_ENGINE=percona`) |
| --- | --- | --- |
| 12 (bookworm) | 8.0 | 8.4 LTS |
| 13 (trixie) | 8.4 LTS | 8.4 LTS |

[Quraşdırma, yeniləmə və pleybuk xəritəsi (rus dilində)](docs/ORCHESTRATION.md)


# **Mühitin imkanları**
- Bütün vacib komponentlərin tam avtomatik quraşdırılması:
  **Ansible, PHP 8.3 (standart), MySQL, Nginx, Apache, Redis, Push & Pull serveri.**
- **VB mühərrikinin seçimi: Oracle MySQL və ya Percona Server 8.4 LTS** (`DB_ENGINE` dəyişəni).
- **Kompozit dəstəyi**.
- Statik faylların **Brotli vasitəsilə ötürülməsi**.
- Standart konfiqurasiyaları dəyişdirmədən **fərdi Nginx konfiqurasiyalarını istifadə etmək** imkanı.
- **Sphinx ilə tam mətn axtarışı** dəstəyi.
- **Sənəd konvertasiya serverinin (`LibreOffice`, `ImageMagick`) quraşdırılması və konfiqurasiyası** imkanı.
- **Netdata quraşdırmaq və monitorinq aparmaq** imkanı.
- Menyudan **nftables firewall idarəetməsi**: CMS və Bitrix24 giriş portlarının vəziyyəti, qaydaların saxlanması və SSH qorunması.

---

# **Menyunun imkanları**
- Saytların siyahısına baxmaq.
- Saytları **əsas və simvolik link rejimində** yaratmaq və silmək.
- Əsas rejimdə sayt yaradıldıqda agentləri **CRON-a** avtomatik köçürmək.
- **Let’s Encrypt SSL sertifikatlarını** çıxarmaq.
- **HTTP → HTTPS yönləndirməsini idarə etmək**.
- **PHP versiyalarını dəyişdirmək**.
- **SMTP konfiqurasiyası** (ümumi və hər sayt üçün ayrıca).
- **Serveri yeniləmək, yenidən başladmaq və söndürmək**.
- Yeni menyu versiyasının çıxışı barədə bildiriş vermək.
- **Tək əmr ilə menyunu yeniləmək**:
  ```bash
  update_menu
  ```
- **İki interfeys dili — rus və ingilis** — sistem lokalına görə avtomatik seçilir (`ru_*` → rus dili, digərləri → ingilis dili); `BS_MENU_LANG` dəyişəni ilə məcburi təyin etmək olar.
- **Bitrix üçün PostgreSQL** — əlavələr menyusundan quraşdırma və silmə, `postgresql.conf` presetləri RAM həcminə görə seçilir.

---

# **Quraşdırma**
### ⚠ **Vacib:** Menyunu **yalnız root istifadəçi olaraq** quraşdırmaq və istifadə etmək tövsiyə olunur.

#### **Debian 12 / Debian 13 üçün tam mühitin quraşdırılması**
##### `CURL` vasitəsilə quraşdırma
```bash
apt install -y curl wget && bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)
```
##### `WGET` vasitəsilə quraşdırma
```bash
apt install -y curl wget && bash <(wget -qO- https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)
```

---

## Verilənlər bazası mühərrikinin seçimi: MySQL və ya Percona Server
Quraşdırıcı **Oracle MySQL** və ya **Percona Server for MySQL 8.4 LTS** seçməyə imkan verir. Hər ikisi eyni xidmətdən (`mysql.service`), eyni konfiqurasiya qovluğundan (`/etc/mysql/conf.d/99-bitrix.cnf`) və eyni autentifikasiya rejimindən (`mysql_native_password`) istifadə edir, ona görə Bitrix hər iki halda eyni işləyir.

```bash
# İnteraktiv seçim (susmaya görə MySQL)
bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)

# Percona Server 8.4 LTS, sualsız
DB_ENGINE=percona bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh) </dev/null

# Oracle MySQL, sualsız
DB_ENGINE=mysql bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh) </dev/null
```


## RAM həcminə görə MySQL/Percona konfiqurasiya presetləri

Quraşdırma zamanı verilənlər bazası parametrləri operativ yaddaşın həcminə görə avtomatik seçilir (`MemTotal`, `/proc/meminfo`).

| RAM, GB | Bufer hovuzu | Temp cədvəllər | Redo jurnalı | Log buferi |
|-----|-----|-----|-----|-----|
| <3 | 768M | 64M | 512M | 32M |
| 3&#8209;6 | 1536M | 96M | 768M | 64M |
| 6&#8209;12 | 3072M | 128M | 1G | 96M |
| 12&#8209;24 | 6144M | 128M | 2G | 128M |
| 24&#8209;48 | 12288M | 256M | 4G | 256M |
| ≥48 | 24576M | 256M | 8G | 256M |

| RAM, GB | Bağlantılar | Cədvəl keşi | Thread keşi | IO |
|-----|-----|-----|-----|-----|
| <3 | 40 | 2000 | 64 | 400&nbsp;/&nbsp;800 |
| 3&#8209;6 | 60 | 4000 | 96 | 600&nbsp;/&nbsp;1200 |
| 6&#8209;12 | 80 | 8000 | 128 | 1000&nbsp;/&nbsp;2000 |
| 12&#8209;24 | 85 | 14336 | 128 | 2000&nbsp;/&nbsp;4000 |
| 24&#8209;48 | 200 | 20000 | 256 | 3000&nbsp;/&nbsp;6000 |
| ≥48 | 300 | 32768 | 256 | 4000&nbsp;/&nbsp;8000 |

Preset ilk uyğun həddə görə seçilir; dəyişənlə məcburi təyin etmək olar:

```bash
MYSQL_PRESET=8g DB_ENGINE=percona bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)
```

İcazə verilən dəyərlər: `2g`, `4g`, `8g`, `16g`, `32g`, `64g` (susmaya görə — `auto`). Parametrlər `/etc/mysql/conf.d/10-bitrix-memory.cnf` faylına yazılır.

## Bitrix portalı üçün PostgreSQL

Menyudan quraşdırılır: `8` → «Əlavə komponentlər» → `4`. MySQL işləməyə davam edir — VBİS portalın quraşdırılması zamanı seçilir.

| RAM, GB | Bufer hovuzu | Planlaşdırıcı keşi | work_mem | Xidmət |
|---|---|---|---|---|
| <3 | 512MB | 1536MB | 4MB | 128MB |
| 3&#8209;6 | 1GB | 3GB | 6MB | 256MB |
| 6&#8209;12 | 2GB | 6GB | 8MB | 512MB |
| 12&#8209;24 | 4GB | 12GB | 12MB | 1GB |
| 24&#8209;48 | 8GB | 24GB | 16MB | 1GB |
| ≥48 | 16GB | 48GB | 24MB | 2GB |

| RAM, GB | Bağlantılar | WAL buferi | Temp buferi |
|---|---|---|---|
| <3 | 40 | 16MB | 8MB |
| 3&#8209;6 | 60 | 16MB | 8MB |
| 6&#8209;12 | 80 | 16MB | 16MB |
| 12&#8209;24 | 85 | 16MB | 24MB |
| 24&#8209;48 | 200 | 16MB | 32MB |
| ≥48 | 300 | 16MB | 48MB |

Parametrlərin tam adları: bufer hovuzu — `shared_buffers`, planlaşdırıcı keşi — `effective_cache_size`, xidmət — `maintenance_work_mem`, bağlantılar — `max_connections`, WAL buferi — `wal_buffers`, temp buferi — `temp_buffers`.

Avtomatik yaradılır: `bitrix` bazası (`LC_CTYPE='C.UTF-8' TEMPLATE template0`), `bitrix` istifadəçisi, `public` sxeminə `GRANT CREATE`, `pgcrypto` genişlənməsi, `pg_hba.conf`-da parol autentifikasiyası.

Preset ilk uyğun həddə görə seçilir; məcburi — `config.sh` faylındakı `BS_POSTGRES_PRESET`.

## Daxil edilmiş asılılıqlar (`vendor/`)

Əvvəllər yad saytlardan yüklənən hər şey repozitoridə — `vendor/`: nginx gzip/zstd modulları
(Debian-da yoxdur), push&pull serveri, Bitrix-in PHP/Nginx/Apache konfiqurasiyaları, Bitrix
quraşdırma skriptləri, Netdata quraşdırma skripti və repozitoriya açarları. Quraşdırıcı `vendor`
qovluğunu `/root/vm_menu/vendor`-a köçürür, `vendor/CHECKSUMS.sha256` yoxlayır və faylları oradan götürür;
şəbəkə yalnız lokal nüsxə olmadıqda istifadə olunur. Yeniləmə — `tools/vendor-fetch.sh`,
yoxlama — `tools/vendor-fetch.sh --check`. Debian, deb.sury.org, MySQL/Percona və Netdata
repozitoriləri qəsdən xarici qalır: onlar paket və təhlükəsizlik yeniləmələrinin mənbəyidir,
daxil edilmiş nüsxələr dərhal köhnələrdi.

### restore.php skripti — yalnız tələb əsasında

`restore.php` serverdə ehtiyat nüsxə arxivini açır, buna görə onu sayt qovluğunda daimi saxlamaq
təhlükəlidir. `bitrixsetup.php`-dən fərqli olaraq o, `vendor/`-a **daxil edilmir**, sayt
yaradılarkən **kopyalanmır** və yalnız menyudan tələb əsasında (`8` → `5` → `1`) rəsmi ünvandan
`https://www.1c-bitrix.ru/download/files/scripts/restore.php` yerləşdirilir (sahibi — sayt
istifadəçisi, hüquqlar `0640`). Portal bərpa olunduqdan sonra skript silinməlidir
(`8` → `5` → `2`). Bunu `manage_restore_script` rolu (`PLACE` / `REMOVE`) və
`manage_restore_script.yaml` pleybuku edir.

Yeni saytın səhifəsi (`index.html`) `site_full_tpl/index.j2` şablonundan yaradılır:
quraşdırma addımları və master düyməsi; `restore.php`-ə keçid yoxdur — yalnız skripti
menyudan yerləşdirmək və bərpadan sonra silmək barədə xatırlatma.

Rəsmi mənbələr: push&pull serveri — `https://repo.bitrix24.tech/vm/push-server-0.4.0.tgz`,
PHP/Nginx/Apache konfiqurasiyaları — `https://dev.1c-bitrix.ru/docs/chm_files/debian.zip`,
quraşdırıcı — `https://www.1c-bitrix.ru/download/scripts/bitrixsetup.php`.

### Bütövlüyün yoxlanması (SHA256)

Hər skript, konfiqurasiya və paketin yoxlama cəmi var. Manifestlər repozitoridədir:
`CHECKSUMS.sha256` (kök: quraşdırıcı, yeniləyici, `tools/`, `repositories/`),
`vm_menu/CHECKSUMS.sha256` (bütün menyu: `menu.sh`, `bash_scripts/`, `ansible/` pleybukları və
rolları, şablonlar və konfiqurasiyalar) və `vendor/CHECKSUMS.sha256` (daxil edilmiş paketlər və
fayllar).

Yoxlamalar avtomatik aparılır: quraşdırma zamanı (bütün manifestlər üzrə `sha256sum -c`,
uyğunsuzluq quraşdırmanı dayandırır), menyunun yenilənməsi zamanı (yüklənmiş menyu işçi
nüsxəni əvəz etməzdən əvvəl yoxlanılır), daxil edilmiş nginx `.deb` paketlərinin quraşdırılmasından
əvvəl və `vendor_get` daxilində hər hansı daxil edilmiş fayl istifadə olunmazdan əvvəl.
Manifestləri yenidən hesablamaq — `tools/checksums.sh --update`, yoxlamaq —
`tools/checksums.sh --check`.

---

# **Menyunu yeniləmək**
Əgər yeni versiya çıxıbsa, onu **tək əmr ilə yeniləyə bilərsiniz**:
```bash
update_menu
```
Menyunu `CURL` və ya `WGET` vasitəsilə əl ilə də yeniləmək mümkündür.
Yeniləmə zamanı cari versiya **avtomatik olaraq ehtiyat nüsxə kimi saxlanır** `/root/backup_vm_menu/`.

#### **`CURL` vasitəsilə yeniləmə**
```bash
bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/update_menu.sh)
```
#### **`WGET` vasitəsilə yeniləmə**
```bash
bash <(wget -qO- https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/update_menu.sh)
```

---

# **İstifadə qaydası**
Menyu **`/root/vm_menu`** qovluğuna quraşdırılır və **simvolik link** yaradılır:
- `/root/menu.sh` → `/root/vm_menu/menu.sh`

Menyunu aşağıdakı əmrlərlə işə salmaq mümkündür:
```bash
./menu.sh   # Əgər /root qovluğundasınızsa
/root/menu.sh   # Digər qovluqdan işə salmaq üçün
```
Bundan əlavə, menyunun yolu **avtomatik olaraq `.profile` / `.bashrc`-ə əlavə edilir**, buna görə **SSH bağlantısı zamanı avtomatik başlayır**.

---

# **Konfiqurasiya**
Menyu çox çevik və konfiqurasiya oluna biləndir.
Bütün parametrləri aşağıdakı faylda dəyişmək mümkündür:
```bash
/root/vm_menu/bash_scripts/config.sh
```
Varsayılan olaraq hər şey optimal şəkildə tənzimlənib, lakin ehtiyac yaranarsa, mühiti fərdi ehtiyaclarınıza uyğun tənzimləyə bilərsiniz.

### İnterfeys dili

Menyu ikidilli: rus və ingilis. Dil sistem lokalına görə avtomatik seçilir:
`ru_RU.UTF-8` (və ya hər hansı `ru_*`) — rus dili; hər hansı digəri, o cümlədən `az_AZ.UTF-8`
və `C.UTF-8` — ingilis dili.

Məcburi seçim — mühit dəyişəni və ya `config.sh` faylındakı `BS_MENU_LANG` parametri:

```bash
BS_MENU_LANG=en /root/menu.sh   # rus lokalı olan serverdə ingilis dili
BS_MENU_LANG=ru /root/menu.sh   # ingilis lokalı olan serverdə rus dili
```

Bütün interfeys sətirləri bir faylda saxlanılır — `/root/vm_menu/bash_scripts/i18n.sh`
(`MSG_RU` və `MSG_EN` lüğətləri).

---

# **Yeniləmələr və yeni imkanlar**
Menyu **yeni versiyalar barədə avtomatik məlumat verir**.
Aşağıdakı əmr ilə onu yeniləyə bilərsiniz:
```bash
update_menu
```
Əgər menyu təcrübələr və ya dəyişikliklər nəticəsində işləmirsə — **yeniləməni işə salın**, və o **işlək versiyaya qaytarılacaq**.

---

Menyu və sorğular üçün rus dilini, ingilis dilini və ya avtomatik seçimi göstərin. `ru_RU.UTF-8` sistem lokali ayrıca seçilir. İnteraktiv olmayan quraşdırma üçün `INSTALL_MENU_LANG=ru|en|auto` və `DB_ENGINE=mysql|percona` dəyişənlərini təyin edin.

- `L` dil seçimini növbəti seanslar və yeniləmələr üçün saxlayır.
- `S` xidmətlərin CPU yükünü, yaddaşını, işləmə müddətini və xəta jurnalını göstərir.
- `D` təsdiqdən sonra 128 MiB müvəqqəti faylı yazır və oxuyur. İnterfeys bilinmədikdə sürətə əsaslanan qiymətləndirmə təxminidir.
- `B` əsas portalın domenini bağlayır, `10` Push&Pull yoxlamalarını və parametrlərini açır.

## Əsas portalın domeni

Domenin DNS qeydlərini, lazım gəlsə `www` qeydini bu serverə yönəldin. HTTP-01 sorğuları 80-ci portdan serverə çatmalıdır. `B` bölməsində sertifikata daxil ediləcək adları seçin. Köməkçi mövcud `bx-site` saytından istifadə edir, HTTPS-i birbaşa və ictimai ünvan vasitəsilə yoxlayır. Xəta zamanı əvvəlki konfiqurasiyanı bərpa edir. Brauzerlər `/bitrix/subws/`, mobil müştərilər `/bitrix/sub/` vasitəsilə abunə olur. PHP hadisələri yerli `127.0.0.1:8895/bitrix/pub/` ünvanında dərc edir. Köməkçi həmçinin `bx-site` üçün Apache konfiqurasiyasında `ServerName`/`ServerAlias` dəyərlərini yeniləyir, buna görə digər saytlar yaradıldıqdan sonra əsas domen işləməyə davam edir. Sayt sertifikatı buraxıldıqda onun yolları `/etc/nginx/ssl_conf/ssl_<domen>.conf` faylına yazılır, 80-ci portdakı `/.well-known/acme-challenge/` sorğuları isə HTTPS-ə yönləndirilmir. Nginx 80 və 443 portlarını IPv4 və IPv6 üzərində dinləyir, buna görə AAAA yazısı olan domen IPv6 ilə də əlçatandır.

Əl ilə işə salınan `U` və `update_menu` quraşdırılmış versiyadan köhnə versiyanı bloklayır. Eyni versiyanı yenidən quraşdırmaq olar. Versiya yoxlaması GitHub API və köhnə keşsiz ehtiyat raw sorğusundan istifadə edir. Başqa sessiya faylları yenilədikdə əsas menyuya qayıdış yeni quraşdırılmış versiyanı açır.

## Quraşdırma jurnalları

Quraşdırıcı işə başlayanda `/root/bitrixvm-install.*` qovluğunun yolunu göstərir. Terminal mərhələləri və aşkar edilən xətaları yarandığı anda göstərir.

- `success.log` — Mərhələlər, uğurlu tapşırıqlar və yekun yoxlamalar.
- `attention.log` — Xətalar, xəbərdarlıqlar və Ansible-ın ötürdüyü tapşırıqların adları.
- `full.log` — Konteksti yoxlamaq üçün APT, Ansible və skriptlərin tam çıxışı.

Quraşdırma dayanarsa, əvvəl `attention.log` faylına, sonra `full.log` faylındakı yaxın sətirlərə baxın. Şərti tapşırığın ötürülməsi normaldır. Qovluğa yalnız root daxil ola bilər. Yekun parol terminalda ayrıca göstərilir.

Ansible vasitəsilə menyu əməliyyatları (sayt yaratmaq, SSL buraxmaq, portalı bağlamaq və əlavələri idarə etmək daxil olmaqla) mərhələləri, yekunu, xətaları və nəticə mesajlarını göstərir. Hər əməliyyatın tam çıxışı `full.log`, `success.log` və `attention.log` faylları olan ayrıca `/root/bitrixvm-menu.XXXXXX` qovluğunda saxlanılır. Yol işə başlamazdan əvvəl göstərilir. Ötürülən şərti tapşırıqların təfərrüatları `attention.log` faylında mövcuddur. Qovluğa yalnız root daxil ola bilər.

## CMS və Bitrix24 tətbiqləri

`8` bəndi hər əlavənin vəziyyətini göstərir. CMS tətbiqləri üçün `8 → 6`, Bitrix24 üçün `8 → 7` seçin. Hər iki qrup Pandoc və bir PDF çeviricisindən, wkhtmltopdf və ya WeasyPrint-dən istifadə edir. Bitrix24 qrupu həmçinin Tesseract və rus dili üçün OCR paketini quraşdırır.

Quraşdırma əvvəl seçilmiş PDF çeviricisini saxlayır və paketləri `dpkg` ilə yoxlayır. Bitrix24 qrupu silindikdə ortaq paketlər saxlanılır. Bitrix24-ə məxsus paketlər silindikdən sonra ortaq paketləri CMS vasitəsilə silmək olar. Əvvəlcə APT-nin silmə planı yoxlanılır.

## Fayl çevirmə serveri

`8 → 2 → 1` bəndi LibreOffice, RabbitMQ, FFmpeg və PHP AMQP quraşdırır. İşçi üçün quraşdırılmış Bitrix nüvəsi və `transformer`, `transformercontroller` modulları tələb olunur. Fayllar yoxdursa, panel Bitrix gözləmə vəziyyətini göstərir. Portal quraşdırıldıqdan və ya bərpa olunduqdan sonra sazlama gözlənilir. Portalı sazlamaq və işçini başlatmaq üçün eyni sayt üzrə `8 → 2 → 1` bəndini təkrarlayın. `active` olduqda portalda kiçik faylın çevrilməsini yoxlayın. Sazlanmış işçi başlamazsa, `systemctl status transformer` və `journalctl -u transformer` əmrlərini yoxlayın.

## Firewall idarəetməsi

İdarə panelinin altındakı tam enli blok IPv4/IPv6 giriş qaydalarını göstərir: `+` açıq, `-` bağlı, `?` naməlum. Yeni quraşdırmada SSH `22/tcp`, sürəti məhdud ICMP/ICMPv6, HTTP `80/tcp`, HTTPS `443/tcp`, loopback və established/related bağlantıları açıqdır. Digər giriş portları bağlıdır. Menyu yenilənməsi mövcud qaydaları saxlayır. Açıq port xidmətin işləməsini və ya provayder firewall-ından keçidi təsdiq etmir.

CMS və Bitrix24 üçün ümumi 22, 80, 443/tcp və ping. Bitrix24 əlavə portları: 5222/5223 (köhnə XMPP), 8890/8891 (NTLM), 8893/8894 (köhnə birbaşa Push), 8895 (yerli nəşr), 8010–8015 (Push abunəsi), 9010–9011/tcp (Push nəşri). Daxili portları ictimai şəbəkədə bağlı saxlayın, klaster üçün yalnız etibarlı şəbəkədən istifadə edin. Xidmət portları: 19999/tcp (isteğe bağlı Netdata), 67/68/udp (DHCP), 137/138/udp və 139/445/tcp (NetBIOS/SMB), 5353/1900/udp (mDNS/SSDP). Yerli şəbəkə portları ictimai giriş üçün bağlı olmalıdır. Netdata HTTPS `/netdata/` vasitəsilə əlçatandır; birbaşa port ayrıca idarə olunur, silinmə seçilmiş qaydaları saxlayır.

**Server → F** bəndində port nömrəsini daxil edib vəziyyətini dəyişin. 80 və 443 üçün izahlı təsdiq tələb olunur, SSH və ping yalnız baxış üçündür, 0 əsas menyuya qayıdır. Açmaq bütün ünvanlara giriş verir. Qaydalar yoxlanılır və `/etc/nftables.conf` faylında saxlanılır, ehtiyat nüsxə `/root/backup_vm_menu/firewall.*` qovluğundadır. Qeyri-standart giriş zənciri və ya aktiv/saxlanmış port uyğunsuzluğu dəyişikliyi bloklayır. Yoxlama: `nft list chain inet filter input`, `nft -c -f /etc/nftables.conf`, `systemctl is-active nftables`.

# **Dəstək, lokalizasiya və təkliflər**
Əgər sualınız və ya təklifiniz varsa, aşağıdakı qrupa qoşulun:
[**Telegram dəstək qrup**](https://t.me/CheapBitrix)
