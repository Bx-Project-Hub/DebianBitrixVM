# **Asosiy menyu**

**Til:** [RU](README.md) · [EN](README_en.md) · [UK](README_uk.md) · [KZ](README_kz.md) · [AZ](README_az.md) · **UZ** · [TM](README_tm.md) · [TJ](README_tj.md) · [KA](README_ka.md)

![Asosiy menyu](images/main_menu_en.png)

# **Ma'lumot**
Bitrix muhiti boshqaruvi uchun menyu, **Debian 12 / Debian 13** uchun moslashtirilgan. Asosiy maqsad — Debian 13 (trixie): loyiha zamonaviy Debian mashinalarida CentOS 9 muhitini almashtiradi.
Muhit **1C-Bitrix rasmiy hujjatlari** asosida yig‘ilgan — [«Debian 13 uchun muhitni sozlash»](https://dev.1c-bitrix.ru/learning/course/index.php?COURSE_ID=32) kursi (paketlar, Nginx, PHP, Apache, MySQL/MariaDB, PostgreSQL, Redis, push-server) — va Bitrix mahsulotlarining rasmiy tizim talablariga mos. Avtomatlashtirish **standart Ansible sxemasi** bo‘yicha qurilgan (`playbooks/` + `roles/`: `defaults`, `vars`, `tasks`, `meta`).

---

## O‘rnatish ketma-ketligi

Asosiy o‘rnatuvchi platforma va manifestlarni tekshiradi, dastlabki sozlashni bajaradi, keyin pochta o‘rami va asosiy sayt uchun Ansible pleybuklarini ishga tushiradi. To‘liq o‘rnatuvchi yangi muhit uchun mo‘ljallangan. Mavjud menyuni `update_menu` orqali yangilang.

| Debian | Oracle MySQL (`DB_ENGINE=mysql`) | Percona (`DB_ENGINE=percona`) |
| --- | --- | --- |
| 12 (bookworm) | 8.0 | 8.4 LTS |
| 13 (trixie) | 8.4 LTS | 8.4 LTS |

[O‘rnatish, yangilash va pleybuklar xaritasi (rus tilida)](docs/ORCHESTRATION.md)


# **Muhit imkoniyatlari**
- Barcha kerakli komponentlarning to'liq avtomatik o'rnatilishi:
  **Ansible, PHP 8.3 (standart), MySQL, Nginx, Apache, Redis, Push & Pull serveri.**
- **MB dvigatelini tanlash: Oracle MySQL yoki Percona Server 8.4 LTS** (`DB_ENGINE` o‘zgaruvchisi).
- **Kompozit qo‘llab-quvvatlanishi**.
- Statik fayllarni **Brotli orqali berish**.
- Standart konfiguratsiyalarni o'zgartirmasdan **shaxsiy Nginx konfiguratsiyalaridan foydalanish** imkoniyati.
- **Sphinx bilan to'liq matn qidiruvini** qo‘llab-quvvatlash.
- **Hujjatlarni konvertatsiya qilish serverini (`LibreOffice`, `ImageMagick`) o‘rnatish va sozlash** imkoniyati.
- **Netdata o‘rnatish va monitoring qilish** imkoniyati.
- Menyudan **nftables fayrvolini boshqarish**: CMS va Bitrix24 kirish portlari holati, qoidalarni saqlash va SSH himoyasi.

---

# **Menyu imkoniyatlari**
- Saytlar ro‘yxatini ko‘rish.
- Saytlarni **yadro va simbolik havola rejimida** yaratish va o‘chirish.
- Yadro rejimida sayt yaratilganda agentlarni **CRON-ga** avtomatik o‘tkazish.
- **Let’s Encrypt SSL sertifikatlarini** chiqarish.
- **HTTP → HTTPS yo‘naltirishini boshqarish**.
- **PHP versiyalarini o‘zgartirish**.
- **SMTP sozlash** (umumiy yoki har bir sayt uchun alohida).
- **Serverni yangilash, qayta ishga tushirish va o‘chirish**.
- Yangi menyu versiyasi chiqishi haqida bildirish.
- **Bitta buyruq bilan menyuni yangilash**:
  ```bash
  update_menu
  ```
- **Ikki interfeys tili — rus va ingliz** — tizim lokaliga qarab avtomatik tanlanadi (`ru_*` → rus tili, boshqalari → ingliz tili); `BS_MENU_LANG` o‘zgaruvchisi bilan majburan belgilash mumkin.
- **Bitrix uchun PostgreSQL** — qo‘shimchalar menyusidan o‘rnatish va o‘chirish, `postgresql.conf` presetlari RAM hajmiga qarab tanlanadi.

---

# **O‘rnatish**
### ⚠ **Muhim:** Menyuni **faqat root foydalanuvchi sifatida** o‘rnatish va ishlatish tavsiya etiladi.

#### **Debian 12 / Debian 13 uchun to‘liq muhitni o‘rnatish**
##### `CURL` orqali o‘rnatish
```bash
apt install -y curl wget && bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)
```
##### `WGET` orqali o‘rnatish
```bash
apt install -y curl wget && bash <(wget -qO- https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)
```

---

## Ma’lumotlar bazasi dvigatelini tanlash: MySQL yoki Percona Server
O‘rnatuvchi **Oracle MySQL** yoki **Percona Server for MySQL 8.4 LTS** ni tanlash imkonini beradi. Ikkalasi ham bir xil xizmat (`mysql.service`), bir xil konfiguratsiya katalogi (`/etc/mysql/conf.d/99-bitrix.cnf`) va bir xil autentifikatsiya rejimidan (`mysql_native_password`) foydalanadi, shu sababli Bitrix ikkala holatda ham bir xil ishlaydi.

```bash
# Interaktiv tanlov (standart — MySQL)
bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)

# Percona Server 8.4 LTS, savolsiz
DB_ENGINE=percona bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh) </dev/null

# Oracle MySQL, savolsiz
DB_ENGINE=mysql bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh) </dev/null
```


## RAM hajmiga qarab MySQL/Percona konfiguratsiya presetlari

O‘rnatish paytida ma’lumotlar bazasi parametrlari operativ xotira hajmiga qarab avtomatik tanlanadi (`MemTotal`, `/proc/meminfo`).

| RAM, GB | Bufer puli | Temp jadvallar | Redo jurnal | Log buferi |
|-----|-----|-----|-----|-----|
| <3 | 768M | 64M | 512M | 32M |
| 3&#8209;6 | 1536M | 96M | 768M | 64M |
| 6&#8209;12 | 3072M | 128M | 1G | 96M |
| 12&#8209;24 | 6144M | 128M | 2G | 128M |
| 24&#8209;48 | 12288M | 256M | 4G | 256M |
| ≥48 | 24576M | 256M | 8G | 256M |

| RAM, GB | Ulanishlar | Jadval keshi | Oqim keshi | IO |
|-----|-----|-----|-----|-----|
| <3 | 40 | 2000 | 64 | 400&nbsp;/&nbsp;800 |
| 3&#8209;6 | 60 | 4000 | 96 | 600&nbsp;/&nbsp;1200 |
| 6&#8209;12 | 80 | 8000 | 128 | 1000&nbsp;/&nbsp;2000 |
| 12&#8209;24 | 85 | 14336 | 128 | 2000&nbsp;/&nbsp;4000 |
| 24&#8209;48 | 200 | 20000 | 256 | 3000&nbsp;/&nbsp;6000 |
| ≥48 | 300 | 32768 | 256 | 4000&nbsp;/&nbsp;8000 |

Preset birinchi mos chegaraga qarab tanlanadi; o‘zgaruvchi bilan majburan belgilash mumkin:

```bash
MYSQL_PRESET=8g DB_ENGINE=percona bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)
```

Ruxsat etilgan qiymatlar: `2g`, `4g`, `8g`, `16g`, `32g`, `64g` (standart — `auto`). Parametrlar `/etc/mysql/conf.d/10-bitrix-memory.cnf` fayliga yoziladi.

## Bitrix portali uchun PostgreSQL

Menyudan o‘rnatiladi: `8` → «Qo‘shimcha komponentlar» → `4`. MySQL ishlashda davom etadi — MB tanlovi portal o‘rnatishda amalga oshiriladi.

| RAM, GB | Bufer puli | Rejalashtiruvchi keshi | work_mem | Xizmat ko‘rsatish |
|---|---|---|---|---|
| <3 | 512MB | 1536MB | 4MB | 128MB |
| 3&#8209;6 | 1GB | 3GB | 6MB | 256MB |
| 6&#8209;12 | 2GB | 6GB | 8MB | 512MB |
| 12&#8209;24 | 4GB | 12GB | 12MB | 1GB |
| 24&#8209;48 | 8GB | 24GB | 16MB | 1GB |
| ≥48 | 16GB | 48GB | 24MB | 2GB |

| RAM, GB | Ulanishlar | WAL buferi | Temp buferi |
|---|---|---|---|
| <3 | 40 | 16MB | 8MB |
| 3&#8209;6 | 60 | 16MB | 8MB |
| 6&#8209;12 | 80 | 16MB | 16MB |
| 12&#8209;24 | 85 | 16MB | 24MB |
| 24&#8209;48 | 200 | 16MB | 32MB |
| ≥48 | 300 | 16MB | 48MB |

Parametrlarning to‘liq nomlari: bufer puli — `shared_buffers`, rejalashtiruvchi keshi — `effective_cache_size`, xizmat ko‘rsatish — `maintenance_work_mem`, ulanishlar — `max_connections`, WAL buferi — `wal_buffers`, temp buferi — `temp_buffers`.

Avtomatik yaratiladi: `bitrix` bazasi (`LC_CTYPE='C.UTF-8' TEMPLATE template0`), `bitrix` foydalanuvchisi, `public` sxemasiga `GRANT CREATE`, `pgcrypto` kengaytmasi, `pg_hba.conf` da parol autentifikatsiyasi.

Preset birinchi mos chegaraga qarab tanlanadi; majburan — `config.sh` dagi `BS_POSTGRES_PRESET`.

## Ichiga olingan bog‘liqliklar (`vendor/`)

Ilgari begona saytlardan yuklanadigan hamma narsa repozitoriyda — `vendor/`: nginx gzip/zstd
modullari (Debian-da yo‘q), push&pull serveri, Bitrix-ning PHP/Nginx/Apache konfiguratsiyalari,
Bitrix o‘rnatish skriptlari, Netdata o‘rnatish skripti va repozitoriy kalitlari. O‘rnatuvchi
`vendor` jildini `/root/vm_menu/vendor` ga ko‘chiradi, `vendor/CHECKSUMS.sha256` ni tekshiradi va
fayllarni o‘sha yerdan oladi; tarmoq faqat mahalliy nusxa bo‘lmaganda ishlatiladi. Yangilash —
`tools/vendor-fetch.sh`, tekshirish — `tools/vendor-fetch.sh --check`. Debian, deb.sury.org,
MySQL/Percona va Netdata repozitoriylari ataylab tashqi bo‘lib qoladi: ular paket va xavfsizlik
yangilanishlari manbai, ichiga olingan nusxalar darhol eskirardi.

### restore.php skripti — faqat so'rov bo'yicha

`restore.php` serverda zaxira nusxa arxivini ochadi, shuning uchun uni sayt katalogida doimiy
saqlash xavfli. `bitrixsetup.php`dan farqli ravishda u `vendor/`da **saqlanmaydi**, sayt
yaratilganda **nusxalanmaydi** va faqat menyudan so'rov bo'yicha (`8` → `5` → `1`) rasmiy
manzildan `https://www.1c-bitrix.ru/download/files/scripts/restore.php` joylashtiriladi
(egasi — sayt foydalanuvchisi, huquqlar `0640`). Portal tiklanganidan keyin skript o'chirilishi
kerak (`8` → `5` → `2`). Buni `manage_restore_script` roli (`PLACE` / `REMOVE`) va
`manage_restore_script.yaml` pleybuki bajaradi.

Yangi sayt sahifasi (`index.html`) `site_full_tpl/index.j2` shablonidan yaratiladi:
o'rnatish qadamlari va master tugmasi; `restore.php` ga havola yo'q — faqat skriptni
menyudan joylashtirish va tiklashdan keyin o'chirish haqida eslatma.

Rasmiy manbalar: push&pull serveri — `https://repo.bitrix24.tech/vm/push-server-0.4.0.tgz`,
PHP/Nginx/Apache konfiguratsiyalari — `https://dev.1c-bitrix.ru/docs/chm_files/debian.zip`,
o'rnatuvchi — `https://www.1c-bitrix.ru/download/scripts/bitrixsetup.php`.

### Butunlikni tekshirish (SHA256)

Har bir skript, konfiguratsiya va paketning nazorat summasi bor. Manifestlar repozitoriyda:
`CHECKSUMS.sha256` (ildiz: o‘rnatuvchi, yangilovchi, `tools/`, `repositories/`),
`vm_menu/CHECKSUMS.sha256` (butun menyu: `menu.sh`, `bash_scripts/`, `ansible/` pleybuklari va
rollari, shablonlar va konfiguratsiyalar) va `vendor/CHECKSUMS.sha256` (ichiga olingan paketlar
va fayllar).

Tekshirishlar avtomatik bajariladi: o‘rnatish paytida (barcha manifestlar bo‘yicha `sha256sum -c`,
nomuvofiqlik o‘rnatishni to‘xtatadi), menyuni yangilashda (yuklangan menyu ishchi nusxani
almashtirishdan oldin tekshiriladi), ichiga olingan nginx `.deb` paketlarini o‘rnatishdan oldin
va `vendor_get` ichida har qanday ichiga olingan fayl ishlatilishidan oldin. Manifestlarni qayta
hisoblash — `tools/checksums.sh --update`, tekshirish — `tools/checksums.sh --check`.

---

# **Menyuni yangilash**
Agar yangi menyu versiyasi chiqqan bo‘lsa, uni **bitta buyruq bilan yangilash mumkin**:
```bash
update_menu
```
Menyuni `CURL` yoki `WGET` orqali qo‘lda ham yangilash mumkin.
Yangilash jarayonida joriy versiya **avtomatik ravishda zaxiraga olinadi** `/root/backup_vm_menu/`.

#### **`CURL` orqali yangilash**
```bash
bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/update_menu.sh)
```
#### **`WGET` orqali yangilash**
```bash
bash <(wget -qO- https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/update_menu.sh)
```

---

# **Foydalanish**
Menyu **`/root/vm_menu`** katalogiga o‘rnatiladi va **simvolik havola** yaratiladi:
- `/root/menu.sh` → `/root/vm_menu/menu.sh`

Menyuni quyidagi buyruqlar bilan ishga tushirish mumkin:
```bash
./menu.sh   # Agar /root katalogida bo‘lsangiz
/root/menu.sh   # Boshqa katalogdan ishga tushirish uchun
```
Shuningdek, menyu yo‘li **avtomatik ravishda `.profile` / `.bashrc`-ga qo‘shiladi**, shuning uchun **SSH** ulanishi bilan darhol ishga tushadi.

---

# **Sozlamalar**
Menyu moslashuvchan va sozlash mumkin.
Barcha parametrlarni quyidagi faylda o‘zgartirish mumkin:
```bash
/root/vm_menu/bash_scripts/config.sh
```
Standart holatda barcha sozlamalar optimal, ammo zarurat bo‘lsa, muhitni o‘zingizga moslashtirishingiz mumkin.

### Interfeys tili

Menyu ikki tilli: rus va ingliz. Til tizim lokaliga qarab avtomatik tanlanadi:
`ru_RU.UTF-8` (yoki har qanday `ru_*`) — rus tili; boshqa har qanday, jumladan `uz_UZ.UTF-8`
va `C.UTF-8` — ingliz tili.

Majburan tanlash — muhit o‘zgaruvchisi yoki `config.sh` faylidagi `BS_MENU_LANG` parametri:

```bash
BS_MENU_LANG=en /root/menu.sh   # rus lokali serverda ingliz tili
BS_MENU_LANG=ru /root/menu.sh   # ingliz lokali serverda rus tili
```

Interfeysning barcha satrlari bitta faylda saqlanadi — `/root/vm_menu/bash_scripts/i18n.sh`
(`MSG_RU` va `MSG_EN` lug‘atlari).

---

# **Yangilanishlar va yangi imkoniyatlar**
Menyu avtomatik ravishda **yangi versiyalar haqida xabar beradi**.
Uni quyidagi buyruq bilan yangilash mumkin:
```bash
update_menu
```
Agar menyu tajribalar yoki o‘zgartirishlar natijasida buzilgan bo‘lsa — **yangilashni ishga tushiring**, va u **ishlaydigan versiyaga qaytadi**.

---

Menyu va so‘rovlar uchun rus, ingliz tilini yoki avtomatik tanlovni belgilang. `ru_RU.UTF-8` tizim lokali alohida sozlanadi. Interaktiv bo‘lmagan o‘rnatishda `INSTALL_MENU_LANG=ru|en|auto` va `DB_ENGINE=mysql|percona` o‘zgaruvchilarini belgilang.

- `L` menyu tilini keyingi seanslar va yangilanishlar uchun saqlaydi.
- `S` xizmatlarning CPU yuklanishini, xotirasini, ishlash vaqtini va xato jurnalini ko‘rsatadi.
- `D` tasdiqdan so‘ng 128 MiB vaqtinchalik faylni yozib, o‘qiydi. Interfeys noma’lum bo‘lsa, tezlik bo‘yicha baho taxminiy.
- `B` asosiy portal domenini bog‘laydi, `10` Push&Pull tekshiruvi va sozlamalarini ochadi.

## Asosiy portal domeni

Domenning DNS yozuvlarini, kerak bo‘lsa `www` yozuvini shu serverga yo‘naltiring. HTTP-01 so‘rovlari 80-port orqali serverga yetib borishi kerak. `B` ustasida sertifikatga kiritiladigan nomlarni tanlang. U mavjud `bx-site` saytini ishlatadi, HTTPS’ni bevosita va ochiq manzil orqali tekshiradi. Xato bo‘lsa, avvalgi konfiguratsiya tiklanadi. Brauzerlar `/bitrix/subws/`, mobil mijozlar `/bitrix/sub/` orqali obuna bo‘ladi. PHP hodisalarni mahalliy `127.0.0.1:8895/bitrix/pub/` orqali yuboradi. Usta shuningdek `bx-site` uchun Apache konfiguratsiyasidagi `ServerName`/`ServerAlias` qiymatlarini yangilaydi, shuning uchun boshqa saytlar yaratilgandan keyin asosiy domen ishlashda davom etadi. Sayt sertifikati chiqarilganda uning yo‘llari `/etc/nginx/ssl_conf/ssl_<domen>.conf` fayliga yoziladi, 80-portdagi `/.well-known/acme-challenge/` so‘rovlari esa HTTPS’ga yo‘naltirilmaydi. Nginx 80 va 443 portlarini IPv4 va IPv6 orqali tinglaydi, shuning uchun AAAA yozuviga ega domen IPv6 orqali ham ochiladi.

Qo‘lda ishga tushiriladigan `U` va `update_menu` o‘rnatilganidan eski versiyani bloklaydi. Xuddi shu versiyani qayta o‘rnatish mumkin. Versiya tekshiruvi GitHub API va eski keshsiz zaxira raw so‘rovidan foydalanadi. Boshqa seans fayllarni yangilasa, asosiy menyuga qaytganda yangi o‘rnatilgan versiya ochiladi.

## O‘rnatish jurnallari

O‘rnatuvchi ish boshida `/root/bitrixvm-install.*` katalogi yo‘lini ko‘rsatadi. Terminalda bosqichlar va aniqlangan xatolar paydo bo‘lishi bilan chiqadi.

- `success.log` — Bosqichlar, muvaffaqiyatli vazifalar va yakuniy tekshiruvlar.
- `attention.log` — Xatolar, ogohlantirishlar va Ansible o‘tkazib yuborgan vazifalarning nomlari.
- `full.log` — Kontekstni tekshirish uchun APT, Ansible va skriptlarning to‘liq chiqishi.

O‘rnatish to‘xtasa, avval `attention.log` faylini, keyin `full.log` dagi qo‘shni qatorlarni tekshiring. Shartli vazifaning o‘tkazib yuborilishi odatiy hol. Katalog faqat root uchun ochiq. Yakuniy parol terminalda alohida ko‘rsatiladi.

Ansible orqali bajariladigan menyu amallari (sayt yaratish, SSL chiqarish, portalni bog‘lash va qo‘shimchalarni boshqarish) bosqichlar, yakun, xatolar va natija xabarlarini ko‘rsatadi. Har bir amalning to‘liq chiqishi `full.log`, `success.log` va `attention.log` fayllari bo‘lgan alohida `/root/bitrixvm-menu.XXXXXX` katalogida saqlanadi. Yo‘l ishga tushirishdan oldin ko‘rsatiladi. O‘tkazib yuborilgan shartli vazifalar tafsilotlari `attention.log` faylida mavjud. Katalog faqat root uchun ochiq.

## CMS va Bitrix24 ilovalari

`8` bandi har bir qo‘shimcha holatini ko‘rsatadi. CMS ilovalari uchun `8 → 6`, Bitrix24 uchun `8 → 7` ni tanlang. Ikkala guruh Pandoc va bitta PDF konvertori — wkhtmltopdf yoki WeasyPrint — dan foydalanadi. Bitrix24 guruhi Tesseract va OCR uchun rus tili paketini ham o‘rnatadi.

O‘rnatish avval tanlangan PDF konvertorini saqlaydi va paketlarni `dpkg` orqali tekshiradi. Bitrix24 guruhi o‘chirilganda umumiy paketlar saqlanadi. Bitrix24 ga xos paketlar o‘chirilgach, umumiy paketlarni CMS orqali o‘chirish mumkin. Avval APT o‘chirish rejasi tekshiriladi.

## Fayllarni konvertatsiya qilish serveri

`8 → 2 → 1` bandi LibreOffice, RabbitMQ, FFmpeg va PHP AMQP ni o‘rnatadi. Ishchi uchun o‘rnatilgan Bitrix yadrosi hamda `transformer` va `transformercontroller` modullari kerak. Fayllar mavjud bo‘lmasa, panel Bitrix kutilayotganini ko‘rsatadi. Portal o‘rnatilgach yoki tiklangach, sozlash kutiladi. Portalni sozlab, ishchini ishga tushirish uchun o‘sha saytga `8 → 2 → 1` bandini takrorlang. `active` holatida portalda kichik fayl konvertatsiyasini sinang. Sozlangan ishchi ishga tushmasa, `systemctl status transformer` va `journalctl -u transformer` ni tekshiring.

## Fayrvolni boshqarish

Boshqaruv panellari ostidagi to‘liq kenglikdagi blok IPv4/IPv6 kirish qoidalarini ko‘rsatadi: `+` ochiq, `-` yopiq, `?` noma’lum. Yangi o‘rnatishda SSH `22/tcp`, tezligi cheklangan ICMP/ICMPv6, HTTP `80/tcp`, HTTPS `443/tcp`, loopback va established/related ulanishlari ruxsat etiladi. Boshqa kirish portlari yopiq. Menyu yangilanishi mavjud qoidalarni saqlaydi. Ochiq port xizmat ishlashini yoki provayder fayrvolidan o‘tishni tasdiqlamaydi.

CMS va Bitrix24 uchun umumiy 22, 80, 443/tcp va ping. Bitrix24 qo‘shimcha portlari: 5222/5223 (eski XMPP), 8890/8891 (NTLM), 8893/8894 (eski bevosita Push), 8895 (mahalliy nashr), 8010–8015 (Push obunasi), 9010–9011/tcp (Push nashri). Ichki portlarni ochiq internetda yopiq tuting, klaster uchun faqat ishonchli tarmoqdan foydalaning. Xizmat portlari: 19999/tcp (ixtiyoriy Netdata), 67/68/udp (DHCP), 137/138/udp va 139/445/tcp (NetBIOS/SMB), 5353/1900/udp (mDNS/SSDP). Mahalliy tarmoq portlari internet uchun yopiq bo‘lsin. Netdata HTTPS `/netdata/` orqali ochiladi, to‘g‘ridan-to‘g‘ri port alohida boshqariladi, o‘chirish tanlangan qoidalarni saqlaydi.

**Server → F** bandida port raqamini kiriting va holatini almashtiring. 80 va 443 uchun tushuntirish bilan tasdiq so‘raladi, SSH va ping faqat ko‘rish uchun, 0 asosiy menyuga qaytaradi. Ochish barcha manzillarga ruxsat beradi. Qoidalar tekshiriladi va `/etc/nftables.conf` da saqlanadi, zaxira nusxasi `/root/backup_vm_menu/firewall.*` katalogida. Nostandart kirish zanjiri yoki faol/saqlangan portlar tafovuti o‘zgarishni bloklaydi. Tekshirish: `nft list chain inet filter input`, `nft -c -f /etc/nftables.conf`, `systemctl is-active nftables`.

# **Qo‘llab-quvvatlash, lokalizatsiya va takliflar**
Savollaringiz yoki takliflaringiz bo‘lsa, qo‘shiling:
[**Telegram qo‘llab-quvvatlash guruhi**](https://t.me/CheapBitrix)
