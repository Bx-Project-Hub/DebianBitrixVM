# Debian BitrixVM

[RU](README.md) · [EN](README_en.md) · [UK](README_uk.md) · [KZ](README_kz.md) · [AZ](README_az.md) · [UZ](README_uz.md) · **TM** · [TJ](README_tj.md) · [KA](README_ka.md)

## Gurmak

Debian BitrixVM Debian 12 ýa-da 13 (amd64) ulgamynda Bitrix gurşawyny gurýar. Gurnawçy Nginx, Apache, deslapky PHP 8.3, Redis we Push&Pull hyzmatlaryny sazlaýar. Gurnama wagty Oracle MySQL 8.4 LTS ýa-da Percona Server for MySQL 8.4 LTS saýlanýar.

Gurnawçyny ýörite bölünen ulgamda root hökmünde işlediň. Ol paketleri täzeleýär we ulgam sazlamalaryny üýtgedýär. Serwerde maglumat bar bolsa, ilki ätiýaçlyk nusgasyny barlaň. Git-i Debian paket dolandyryjysy bilen guruň.

```bash
git clone https://github.com/Bx-Project-Hub/DebianBitrixVM.git
cd DebianBitrixVM
bash tools/checksums.sh --check
bash install_full_environment.sh
```

Menýu we soraglar üçin rus dilini, iňlis dilini ýa-da awtomatik saýlawy belläň. `ru_RU.UTF-8` ulgam lokaly aýratyn sazlanýar. Interaktiw däl gurnama üçin `INSTALL_MENU_LANG=ru|en|auto` we `DB_ENGINE=mysql|percona` üýtgeýänlerini düzüň.

## Menýu we täzeleme

```bash
/root/menu.sh
update_menu
```

Menýu interaktiw SSH seansynda awtomatik açylýar. `U` menýuny täzeleýär, `C` gündelik täzelemäni açýar ýa-da öçürýär. Täzeleýji barlag jemlerini barlaýar we öňki nusgany `/root/backup_vm_menu` bukjasynda saklaýar.

- `L` menýunyň dilini indiki seanslar we täzelemeler üçin ýatda saklaýar.
- `S` hyzmatlaryň CPU ýüküni, operatiw ýadyny, iş wagtyny we näsaz hyzmatlaryň žurnalyny görkezýär.
- `D` tassyklamadan soň 128 MiB wagtlaýyn faýly ýazýar we okaýar. Interfeýs näbelli bolsa, tizlige esaslanýan netije çaklamadyr.
- `B` esasy portalyň domenini baglaýar, `10` Push&Pull barlaglaryny we sazlamalaryny açýar.

## Esasy portalyň domeni

Domeniň DNS ýazgylaryny, gerek bolsa `www` ýazgysyny şu serwere gönükdiriň. HTTP-01 soraglary 80-nji port arkaly serwere ýetmeli. `B` ussasynda sertifikata goşuljak atlary saýlaň. Ussa bar bolan `bx-site` saýtyny ulanýar, HTTPS-i göni we köpçülige açyk salgy arkaly barlaýar. Ýalňyşlyk ýüze çyksa, öňki sazlamalary dikeldýär. Brauzerler `/bitrix/subws/`, mobil müşderiler `/bitrix/sub/` arkaly abuna bolýarlar. PHP wakalary ýerli `127.0.0.1:8895/bitrix/pub/` salgysyna iberýär.

## Saýtlar we hyzmat ediş

`full` tertibi aýratyn ýadro we maglumat binýadyny döredýär, `link` umumy ýadrony ulanýar. Saýty pozmazdan ozal faýllaryň we binýadyň ätiýaçlyk nusgasyny alyň. Menýu PHP, HTTPS, SMTP, PostgreSQL, Sphinx, Netdata, memcached we faýl öwrüjisini dolandyrýar. `restore.php` faýlyny diňe dikeldiş wagtynda ýerleşdiriň.

Manifestleri `bash tools/checksums.sh --check` bilen barlaň.

## Gurnama žurnallary

Gurnaýjy işe başlanda `/root/bitrixvm-install.*` bukjasynyň ýoluny görkezýär. Terminalda tapgyrlar we ýüze çykarylan ýalňyşlyklar şol bada görünýär.

- `success.log` — Tapgyrlar, üstünlikli tamamlanan işler we jemleýji barlaglar.
- `attention.log` — Ýalňyşlyklar, duýduryşlar we Ansible-yň geçiren işleriniň atlary.
- `full.log` — Ýagdaýy anyklamak üçin APT, Ansible we skriptleriň doly çykyşy.

Gurnama dursa, ilki `attention.log` faýlyny, soňra `full.log` faýlyndaky goňşy setirleri barlaň. Şertli işiň geçirilmegi adaty ýagdaý. Bukja diňe root üçin elýeterli. Ahyrky parol terminalda aýratyn görkezilýär.

## CMS we Bitrix24 programmalary

`8` bendi her goşundynyň ýagdaýyny görkezýär. CMS programmalary üçin `8 → 6`, Bitrix24 üçin `8 → 7` saýlaň. Iki topar hem Pandoc we bir PDF öwrüjisini, wkhtmltopdf ýa-da WeasyPrint ulanýar. Bitrix24 topary Tesseract-y we OCR üçin rus dili paketini hem gurýar.

Gurnama öň saýlanan PDF öwrüjisini saklaýar we paketleri `dpkg` arkaly barlaýar. Bitrix24 topary aýrylanda umumy paketler saklanýar. Bitrix24-e mahsus paketler aýrylandan soň umumy paketleri CMS arkaly aýryp bolýar. Ilki APT-niň aýyrmak meýilnamasy barlanýar.
