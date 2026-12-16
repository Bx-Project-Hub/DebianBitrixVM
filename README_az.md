# Debian BitrixVM

[RU](README.md) · [EN](README_en.md) · [UK](README_uk.md) · [KZ](README_kz.md) · **AZ** · [UZ](README_uz.md) · [TM](README_tm.md) · [TJ](README_tj.md) · [KA](README_ka.md)

## Quraşdırma

Debian BitrixVM Debian 12 və 13 (amd64) sistemlərində Bitrix mühiti qurur. Quraşdırıcı Nginx, Apache, standart olaraq PHP 8.3, Redis və Push&Pull-u sazlayır. Quraşdırma zamanı Oracle MySQL 8.4 LTS və ya Percona Server for MySQL 8.4 LTS seçilir.

Quraşdırıcını ayrılmış sistemdə root kimi işə salın. Skript paketləri yeniləyir və sistem konfiqurasiyasını dəyişir. Serverdə məlumat varsa, əvvəlcə ehtiyat nüsxəni yoxlayın. Git-i Debian paket meneceri ilə quraşdırın.

```bash
git clone https://github.com/Bx-Project-Hub/DebianBitrixVM.git
cd DebianBitrixVM
bash tools/checksums.sh --check
bash install_full_environment.sh
```

Menyu və sorğular üçün rus dilini, ingilis dilini və ya avtomatik seçimi göstərin. `ru_RU.UTF-8` sistem lokali ayrıca seçilir. İnteraktiv olmayan quraşdırma üçün `INSTALL_MENU_LANG=ru|en|auto` və `DB_ENGINE=mysql|percona` dəyişənlərini təyin edin.

## Menyu və yeniləmə

```bash
/root/menu.sh
update_menu
```

Menyu interaktiv SSH seansında avtomatik açılır. `U` menyunu yeniləyir, `C` gündəlik yeniləməni qoşur və ya söndürür. Yeniləyici nəzarət cəmlərini yoxlayır və əvvəlki nüsxəni `/root/backup_vm_menu` qovluğunda saxlayır.

- `L` dil seçimini növbəti seanslar və yeniləmələr üçün saxlayır.
- `S` xidmətlərin CPU yükünü, yaddaşını, işləmə müddətini və xəta jurnalını göstərir.
- `D` təsdiqdən sonra 128 MiB müvəqqəti faylı yazır və oxuyur. İnterfeys bilinmədikdə sürətə əsaslanan qiymətləndirmə təxminidir.
- `B` əsas portalın domenini bağlayır, `10` Push&Pull yoxlamalarını və parametrlərini açır.

## Əsas portalın domeni

Domenin DNS qeydlərini, lazım gəlsə `www` qeydini bu serverə yönəldin. HTTP-01 sorğuları 80-ci portdan serverə çatmalıdır. `B` bölməsində sertifikata daxil ediləcək adları seçin. Köməkçi mövcud `bx-site` saytından istifadə edir, HTTPS-i birbaşa və ictimai ünvan vasitəsilə yoxlayır. Xəta zamanı əvvəlki konfiqurasiyanı bərpa edir. Brauzerlər `/bitrix/subws/`, mobil müştərilər `/bitrix/sub/` vasitəsilə abunə olur. PHP hadisələri yerli `127.0.0.1:8895/bitrix/pub/` ünvanında dərc edir.

## Saytlar və xidmət

`full` rejimi ayrıca nüvə və verilənlər bazası yaradır, `link` ortaq nüvədən istifadə edir. Saytı silməzdən əvvəl faylları və bazanı ehtiyat nüsxəyə alın. Menyudan PHP, HTTPS, SMTP, PostgreSQL, Sphinx, Netdata, memcached və fayl çevirmə xidmətini idarə etmək olar. `restore.php` faylını yalnız bərpa müddətində saxlayın.

Manifestləri yoxlamaq üçün `bash tools/checksums.sh --check` işlədin.

## Quraşdırma jurnalları

Quraşdırıcı işə başlayanda `/root/bitrixvm-install.*` qovluğunun yolunu göstərir. Terminal mərhələləri və aşkar edilən xətaları yarandığı anda göstərir.

- `success.log` — Mərhələlər, uğurlu tapşırıqlar və yekun yoxlamalar.
- `attention.log` — Xətalar, xəbərdarlıqlar və Ansible-ın ötürdüyü tapşırıqların adları.
- `full.log` — Konteksti yoxlamaq üçün APT, Ansible və skriptlərin tam çıxışı.

Quraşdırma dayanarsa, əvvəl `attention.log` faylına, sonra `full.log` faylındakı yaxın sətirlərə baxın. Şərti tapşırığın ötürülməsi normaldır. Qovluğa yalnız root daxil ola bilər. Yekun parol terminalda ayrıca göstərilir.

## CMS və Bitrix24 tətbiqləri

`8` bəndi hər əlavənin vəziyyətini göstərir. CMS tətbiqləri üçün `8 → 6`, Bitrix24 üçün `8 → 7` seçin. Hər iki qrup Pandoc və bir PDF çeviricisindən, wkhtmltopdf və ya WeasyPrint-dən istifadə edir. Bitrix24 qrupu həmçinin Tesseract və rus dili üçün OCR paketini quraşdırır.

Quraşdırma əvvəl seçilmiş PDF çeviricisini saxlayır və paketləri `dpkg` ilə yoxlayır. Bitrix24 qrupu silindikdə ortaq paketlər saxlanılır. Bitrix24-ə məxsus paketlər silindikdən sonra ortaq paketləri CMS vasitəsilə silmək olar. Əvvəlcə APT-nin silmə planı yoxlanılır.
