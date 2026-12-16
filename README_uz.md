# Debian BitrixVM

[RU](README.md) · [EN](README_en.md) · [UK](README_uk.md) · [KZ](README_kz.md) · [AZ](README_az.md) · **UZ** · [TM](README_tm.md) · [TJ](README_tj.md) · [KA](README_ka.md)

## O‘rnatish

Debian BitrixVM Debian 12 yoki 13 (amd64) tizimida Bitrix muhitini o‘rnatadi. O‘rnatuvchi Nginx, Apache, standart PHP 8.3, Redis va Push&Pull xizmatlarini sozlaydi. O‘rnatishda Oracle MySQL 8.4 LTS yoki Percona Server for MySQL 8.4 LTS tanlanadi.

O‘rnatuvchini ajratilgan serverda root nomidan ishga tushiring. U paketlarni yangilaydi va tizim sozlamalarini o‘zgartiradi. Serverda ma’lumot bo‘lsa, zaxira nusxasini oldindan tekshiring. Avval Debian paket menejeri orqali Git o‘rnating.

```bash
git clone https://github.com/Bx-Project-Hub/DebianBitrixVM.git
cd DebianBitrixVM
bash tools/checksums.sh --check
bash install_full_environment.sh
```

Menyu va so‘rovlar uchun rus, ingliz tilini yoki avtomatik tanlovni belgilang. `ru_RU.UTF-8` tizim lokali alohida sozlanadi. Interaktiv bo‘lmagan o‘rnatishda `INSTALL_MENU_LANG=ru|en|auto` va `DB_ENGINE=mysql|percona` o‘zgaruvchilarini belgilang.

## Menyu va yangilash

```bash
/root/menu.sh
update_menu
```

Menyu interaktiv SSH seansida avtomatik ochiladi. `U` menyuni yangilaydi, `C` kundalik yangilashni yoqadi yoki o‘chiradi. Yangilovchi nazorat yig‘indilarini tekshiradi va oldingi nusxani `/root/backup_vm_menu` katalogida saqlaydi.

- `L` menyu tilini keyingi seanslar va yangilanishlar uchun saqlaydi.
- `S` xizmatlarning CPU yuklanishini, xotirasini, ishlash vaqtini va xato jurnalini ko‘rsatadi.
- `D` tasdiqdan so‘ng 128 MiB vaqtinchalik faylni yozib, o‘qiydi. Interfeys noma’lum bo‘lsa, tezlik bo‘yicha baho taxminiy.
- `B` asosiy portal domenini bog‘laydi, `10` Push&Pull tekshiruvi va sozlamalarini ochadi.

## Asosiy portal domeni

Domenning DNS yozuvlarini, kerak bo‘lsa `www` yozuvini shu serverga yo‘naltiring. HTTP-01 so‘rovlari 80-port orqali serverga yetib borishi kerak. `B` ustasida sertifikatga kiritiladigan nomlarni tanlang. U mavjud `bx-site` saytini ishlatadi, HTTPS’ni bevosita va ochiq manzil orqali tekshiradi. Xato bo‘lsa, avvalgi konfiguratsiya tiklanadi. Brauzerlar `/bitrix/subws/`, mobil mijozlar `/bitrix/sub/` orqali obuna bo‘ladi. PHP hodisalarni mahalliy `127.0.0.1:8895/bitrix/pub/` orqali yuboradi.

## Saytlar va xizmat ko‘rsatish

`full` rejimida saytning yadrosi va bazasi alohida, `link` rejimida yadro umumiy. Saytni o‘chirishdan oldin fayllar va bazani zaxiralang. Menyu PHP, HTTPS, SMTP, PostgreSQL, Sphinx, Netdata, memcached va fayl konvertorini boshqaradi. `restore.php` faylini faqat tiklash vaqtida joylashtiring.

Manifestlarni `bash tools/checksums.sh --check` bilan tekshiring.

## O‘rnatish jurnallari

O‘rnatuvchi ish boshida `/root/bitrixvm-install.*` katalogi yo‘lini ko‘rsatadi. Terminalda bosqichlar va aniqlangan xatolar paydo bo‘lishi bilan chiqadi.

- `success.log` — Bosqichlar, muvaffaqiyatli vazifalar va yakuniy tekshiruvlar.
- `attention.log` — Xatolar, ogohlantirishlar va Ansible o‘tkazib yuborgan vazifalarning nomlari.
- `full.log` — Kontekstni tekshirish uchun APT, Ansible va skriptlarning to‘liq chiqishi.

O‘rnatish to‘xtasa, avval `attention.log` faylini, keyin `full.log` dagi qo‘shni qatorlarni tekshiring. Shartli vazifaning o‘tkazib yuborilishi odatiy hol. Katalog faqat root uchun ochiq. Yakuniy parol terminalda alohida ko‘rsatiladi.

## CMS va Bitrix24 ilovalari

`8` bandi har bir qo‘shimcha holatini ko‘rsatadi. CMS ilovalari uchun `8 → 6`, Bitrix24 uchun `8 → 7` ni tanlang. Ikkala guruh Pandoc va bitta PDF konvertori — wkhtmltopdf yoki WeasyPrint — dan foydalanadi. Bitrix24 guruhi Tesseract va OCR uchun rus tili paketini ham o‘rnatadi.

O‘rnatish avval tanlangan PDF konvertorini saqlaydi va paketlarni `dpkg` orqali tekshiradi. Bitrix24 guruhi o‘chirilganda umumiy paketlar saqlanadi. Bitrix24 ga xos paketlar o‘chirilgach, umumiy paketlarni CMS orqali o‘chirish mumkin. Avval APT o‘chirish rejasi tekshiriladi.
