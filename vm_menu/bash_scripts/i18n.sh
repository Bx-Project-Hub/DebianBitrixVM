#!/bin/bash
# Локализация меню Debian BitrixVM.
#
# Язык интерфейса выбирается автоматически по локали системы:
#   * локаль начинается с ru (ru_RU.UTF-8 и т. п.) → русский интерфейс;
#   * любая другая локаль (en_US, uk_UA, C, C.UTF-8, пустая) → английский.
# Принудительный выбор: BS_MENU_LANG="ru" | "en" | "auto" в config.sh
# или переменной окружения: BS_MENU_LANG=en /root/menu.sh
#
# Все строки интерфейса — через функцию t:
#   echo "   $(t menu.sites)"                 — строка без параметров
#   printf '   %s\n' "$(t php.done "8.3.36")" — строка с параметром %s
#
# ВАЖНО: в строках с параметрами не должно быть «лишних» символов %,
# иначе printf истолкует их как спецификаторы.

# Настройка хранится отдельно от меню, чтобы сохраняться при обновлении.
function save_menu_language() {
    local language="$1" file="${BS_MENU_LANG_FILE:-/root/.config/debianbitrixvm/language}" tmp
    case "$language" in ru|en|auto) ;; *) return 1 ;; esac
    (umask 077; mkdir -p -- "${file%/*}") || return 1
    tmp="$(mktemp "$file.XXXXXX")" || return 1
    if ! printf '%s\n' "$language" > "$tmp" || ! mv -fT -- "$tmp" "$file"; then
        rm -f -- "$tmp"
        return 1
    fi
}

# Определение языка интерфейса по локали.
function detect_menu_lang() {
    case "${BS_MENU_LANG:-auto}" in
        ru|en) printf '%s' "${BS_MENU_LANG}"; return 0 ;;
    esac

    local saved file="${BS_MENU_LANG_FILE:-/root/.config/debianbitrixvm/language}"
    if [[ -r "$file" ]] && read -r saved < "$file"; then
        case "$saved" in ru|en) printf '%s' "$saved"; return 0 ;; esac
    fi

    # BS_LOCALE_ORIGINAL выставляется в menu.sh ДО принудительного C.UTF-8,
    # иначе выбор языка зависел бы от подмены локали ради Ansible.
    local loc="${BS_LOCALE_ORIGINAL:-${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}}"
    local lang_pref="${LANGUAGE:-}"

    # LANGUAGE=ru:en_US — glibc отдаёт приоритет этому списку
    if [ -n "$lang_pref" ]; then
        case "$lang_pref" in
            ru|ru:*|ru_*) printf 'ru'; return 0 ;;
        esac
        case "$lang_pref" in
            en|en:*|en_*) printf 'en'; return 0 ;;
        esac
    fi

    case "$loc" in
        ru|ru_*|ru.*|russian*) printf 'ru' ;;
        *)                     printf 'en' ;;
    esac
}

# Активный словарь (заполняется в i18n_init) и словари языков.
declare -A MSG

# ---------------------------------------------------------------- русский ---
declare -A MSG_RU=(

    # Общее
    [common.yes]="да"
    [common.no]="нет"
    [common.na]="н/д"
    [common.unknown]="неизвестен"
    [common.undefined]="не определена"
    [common.cancelled]="Отменено."
    [common.enter_command]="Введите команду:"
    [common.press_enter]="Нажмите Enter, чтобы вернуться в меню. "
    [common.back_main]="Вернуться в главное меню"
    [common.back]="Назад"
    [common.check_params]="Проверьте параметры:"
    [common.vendor_checksum]="Ошибка: SHA256 не совпадает для %s"
    [common.invalid_email]="Ошибка: некорректный e-mail."
    [common.unknown_command]="Ошибка: неизвестная команда \"%s\". Введите H для справки."
    [common.unknown_command_short]="Ошибка: неизвестная команда."
    [common.confirm_default]="Выполнить действие?"
    [common.need_root]="Ошибка: меню нужно запускать от пользователя root."
    [common.need_root_hint]="Используйте: sudo /root/menu.sh"
    [tracker.logs]="Журналы операции: %s"
    [tracker.log_error]="Ошибка записи журналов: %s"
    [tracker.failed]="Операция завершилась с ошибкой (код %s). Подробности: %s"
    [tracker.done]="Операция завершена. Предупреждения и пропуски: %s"
    [common.cancel_hint]="0 — отмена"
    [common.gb]="ГБ"
    [common.dhms]="%d д %d ч %d мин"
    [common.hm]="%d ч %d мин"
    [common.m]="%d мин"

    # Запуск
    [boot.unsupported]="Внимание: меню рассчитано на Debian 12 и Debian 13."
    [boot.current_os]="Текущая ОС: %s %s."
    [boot.continue]="Продолжение через 5 секунд..."

    # Главное меню
    [menu.tagline]="— управление окружением Bitrix"
    [menu.label_os]="ОС:"
    [menu.services]="Сервисы:"
    [menu.section_sites]="Сайты"
    [menu.section_access]="Доступ и безопасность"
    [menu.section_env]="Окружение"
    [menu.section_server]="Сервер"
    [menu.item_sites]="Список сайтов"
    [menu.item_sites_hint]="(каталоги, тип, HTTPS, document root)"
    [menu.item_add]="Создать сайт"
    [menu.item_add_hint]="(собственное ядро или ссылки на общее ядро)"
    [menu.item_delete]="Удалить сайт"
    [menu.item_delete_hint]="(каталог, конфигурация, база данных)"
    [menu.item_ssl]="Выпустить сертификат Let's Encrypt для сайта"
    [menu.item_redirect]="Включить или выключить редирект HTTP → HTTPS"
    [menu.item_php]="Сменить версию PHP"
    [menu.item_php_hint]="(текущая: %s)"
    [menu.item_smtp]="Настроить SMTP для отправки писем"
    [menu.item_addons]="Установить или удалить дополнения"
    [menu.item_addons_hint]="(Sphinx, конвертер, Netdata, PostgreSQL, restore.php)"
    [menu.item_emulate_on]="Включить эмуляцию BitrixVM (переменная %s)"
    [menu.item_emulate_off]="Выключить эмуляцию BitrixVM (текущая версия: %s)"
    [menu.item_update_pkgs]="Обновить пакеты системы"
    [menu.item_update_pkgs_hint]="(apt update && apt upgrade)"
    [menu.item_reboot]="Перезагрузить сервер"
    [menu.item_poweroff]="Выключить сервер"
    [menu.item_menu_new]="Обновить меню до новой версии"
    [menu.item_menu_current]="Обновить меню"
    [menu.item_menu_current_hint]="(переустановить текущую версию)"
    [menu.item_help]="Подробная справка по пунктам меню"
    [menu.item_exit]="Выход"
    [menu.new_version]="\e[33m
          Доступна новая версия меню Debian BitrixVM.
          Текущая версия: %s → новая: %s
          Ссылка: \e]8;;%s\a%s\e]8;;\a
          Обновить: команда \"update_menu\" или пункт \"U\" в меню.\n\e[0m"
    [menu.update_action]="Доступно обновление меню: введите \"update_menu\" или выберите пункт \"U\"."

    # Сайты
    [sites.in_path]="Сайты в %s:"
    [sites.col_dir]="Каталог сайта"
    [sites.col_type]="Тип"
    [sites.col_default]="По умолч."
    [sites.col_https]="HTTPS"
    [sites.col_docroot]="Document root"
    [sites.none]="Сайты не найдены."
    [sites.none_in]="Сайты не найдены в %s."
    [sites.type_note]="Тип: full — собственное ядро сайта, link — символические ссылки на общее ядро."
    [sites.choose_default]="Выберите сайт"
    [sites.choose_suffix]="%s (номер, %s): "
    [sites.invalid_number]="Ошибка: неверный номер."

    # Создание сайта
    [add.title]="Меню → Создание сайта"
    [add.domain_prompt]="Домен сайта (например, example.ru; %s): "
    [add.invalid_domain]="Ошибка: некорректный домен. Пример: example.ru"
    [add.dir_exists]="Ошибка: каталог %s уже существует."
    [add.mode_title]="Режим создания:"
    [add.mode_full]="full — собственное ядро Bitrix в каталоге сайта (для нового сайта)"
    [add.mode_link]="link — символические ссылки на ядро существующего сайта (мультисайтовость)"
    [add.mode_prompt]="Выберите режим [1]: "
    [add.source_prompt]="Путь к сайту-источнику ядра [%s]: "
    [add.no_bitrix]="Ошибка: в %s нет каталога bitrix."
    [add.db_name_prompt]="Имя базы данных [%s]: "
    [add.db_user_prompt]="Пользователь базы данных [%s]: "
    [add.db_exists]="Ошибка: база данных %s уже существует."
    [add.user_exists]="Ошибка: пользователь MySQL %s уже существует."
    [add.confirm_ssl]="Выпустить сертификат Let's Encrypt после создания сайта?"
    [add.confirm_www]="Выпустить сертификат также для www.%s?"
    [add.confirm_redirect]="Включить редирект HTTP → HTTPS?"
    [add.param_domain]="Домен:"
    [add.param_mode]="Режим:"
    [add.param_core]="Ядро сайта:"
    [add.param_db]="База данных:"
    [add.param_db_value]="%s (пользователь %s)"
    [add.param_ssl]="Let's Encrypt:"
    [add.param_ssl_value]="%s"
    [add.param_ssl_value_full]="%s (%s, www: %s)"
    [add.param_redirect]="HTTPS-редирект:"
    [add.confirm_create]="Создать сайт %s?"

    # Удаление сайта
    [del.title]="Меню → Удаление сайта"
    [del.warning]="Будут удалены каталог сайта, конфигурации Nginx/Apache и (для режима full) база данных."
    [del.choose]="Какой сайт удалить"
    [del.param_site]="Сайт:"
    [del.param_dir]="Каталог:"
    [del.param_type]="Тип:"
    [del.param_db]="База:"
    [del.param_db_value]="%s (пользователь %s)"
    [del.confirm_prompt]="Для подтверждения введите имя сайта (%s): "

    # Let's Encrypt
    [le.title]="Меню → Сертификат Let's Encrypt"
    [le.http01]="Сертификат выпускается по протоколу HTTP-01: домен должен уже указывать на этот сервер, а порт 80 — быть доступен извне."
    [le.choose]="Для какого сайта выпустить сертификат"
    [le.email_prompt]="E-mail для Let's Encrypt: "
    [le.confirm]="Выпустить сертификат для %s?"

    # Редирект
    [redir.title]="Меню → Редирект HTTP → HTTPS"
    [redir.choose]="Для какого сайта изменить редирект"
    [redir.enabled]="Сейчас редирект ВКЛЮЧЁН."
    [redir.disabled]="Сейчас редирект ВЫКЛЮЧЕН."
    [redir.confirm_disable]="Выключить редирект HTTP → HTTPS для %s?"
    [redir.confirm_enable]="Включить редирект HTTP → HTTPS для %s?"

    # PHP
    [php.title]="Меню → Смена версии PHP"
    [php.current]="Текущая версия PHP: %s"
    [php.available]="Доступные для установки версии PHP:"
    [php.cant_list]="Не удалось получить список версий PHP (apt-cache search)."
    [php.check_repo]="Проверьте, что подключён репозиторий deb.sury.org."
    [php.version_prompt]="Введите версию PHP для установки (например, 8.3; %s): "
    [php.unsupported]="Ошибка: версия %s не поддерживается меню (доступно: %s)."
    [php.unavailable]="Ошибка: версия PHP %s недоступна в подключённых репозиториях."
    [php.confirm]="Установить PHP %s и переключить Apache на неё?"
    [php.no_version]="Ошибка: не указана версия PHP."
    [php.no_repo]="Ошибка: не подключён репозиторий deb.sury.org (/etc/apt/sources.list.d/sury-php.list)."
    [php.install_env]="Установите окружение через install_full_environment.sh."
    [php.installing]="Установка PHP %s..."
    [php.install_failed]="Ошибка: не удалось установить PHP %s."
    [php.cant_download_configs]="Предупреждение: не удалось скачать конфигурацию Bitrix (debian.zip)."
    [php.cant_enable_mod]="Ошибка: не удалось включить mod_php %s для Apache."
    [php.done]="Готово. Активная версия PHP: %s."

    # SMTP
    [smtp.title]="Меню → SMTP"
    [smtp.item_site]="Настроить или обновить SMTP-аккаунт для сайта"
    [smtp.item_default]="Настроить общий аккаунт default (используется, если для сайта аккаунт не задан)"
    [smtp.item_show]="Показать сохранённые аккаунты"
    [smtp.saved]="Сохранённые SMTP-аккаунты (%s):"
    [smtp.no_file]="Файл не найден. Аккаунты ещё не настраивались."
    [smtp.no_accounts]="Аккаунты не найдены."
    [smtp.configure_title]="Меню → SMTP → Настройка аккаунта"
    [smtp.choose_site]="Для какого сайта настроить SMTP"
    [smtp.account]="Аккаунт: %s"
    [smtp.account_note]="(это имя должно совпадать с доменом сайта: Apache передаёт его в msmtp-wrapper)"
    [smtp.host_prompt]="SMTP-сервер (например, smtp.yandex.ru): "
    [smtp.port_prompt]="Порт SMTP [587]: "
    [smtp.from_prompt]="Адрес отправителя [%s]: "
    [smtp.confirm_auth]="Требуется авторизация на SMTP-сервере?"
    [smtp.auth_method_prompt]="Метод авторизации (auto/plain/login/cram-md5) [auto]: "
    [smtp.login_prompt]="Логин: "
    [smtp.password_prompt]="Пароль: "
    [smtp.confirm_tls]="Использовать TLS?"
    [smtp.param_account]="Аккаунт:"
    [smtp.param_server]="Сервер:"
    [smtp.param_from]="От:"
    [smtp.param_auth]="Авторизация:"
    [smtp.param_auth_on]="включена (логин %s, метод %s)"
    [smtp.param_auth_off]="выключена"
    [smtp.param_tls]="TLS:"
    [smtp.confirm_save]="Сохранить настройки SMTP?"

    # Дополнения
    [ext.status_installed]="установлено"
    [ext.status_absent]="не установлено"
    [ext.status_partial]="установлено частично"
    [ext.status_service]="установлено · %s"
    [ext.status_conversion]="установлено · Transformer %s / RabbitMQ %s"
    [ext.status_packages]="установлено %s из %s"
    [ext.status_restore]="размещён на сайтах: %s"
    [conv.ready]="Конвертер настроен."
    [conv.pending]="Зависимости конвертера готовы. Установите или восстановите Битрикс с модулями transformer и transformercontroller, затем повторите 8 → 2 → 1."
    [conv.await_portal]="ожидает Битрикс"
    [conv.await_config]="ожидает настройки"
    [conv.worker_failed]="Воркер не запущен. Проверьте systemctl status transformer и journalctl -u transformer."
    [conv.failed]="Операция конвертера завершилась ошибкой (Ansible, код %s)."
    [ext.title]="Дополнительные компоненты"
    [ext.sphinx]="Sphinx — полнотекстовый поиск (пакет %s)"
    [ext.converter]="Сервер конвертации файлов (LibreOffice + RabbitMQ + transformer)"
    [ext.netdata]="Netdata — мониторинг ресурсов сервера"
    [sphinx.ready]="Sphinx установлен, служба запущена и ответила на проверку."
    [sphinx.failed]="Операция Sphinx завершилась ошибкой (Ansible, код %s)."
    [sphinx.title]="Меню → Sphinx (полнотекстовый поиск)"
    [sphinx.install]="Установить Sphinx"
    [sphinx.delete]="Удалить Sphinx"
    [sphinx.confirm_install]="Установить Sphinx (%s)?"
    [sphinx.confirm_delete]="Удалить Sphinx?"
    [netdata.title]="Меню → Netdata (мониторинг)"
    [netdata.install]="Установить Netdata"
    [netdata.delete]="Удалить Netdata"
    [netdata.confirm_install]="Установить Netdata?"
    [netdata.confirm_delete]="Удалить Netdata?"
    [conv.title]="Меню → Сервер конвертации файлов"
    [conv.note]="Компоненты: LibreOffice, RabbitMQ, transformer (служба обработки файлов)."
    [conv.need_site]="Для запуска воркера нужны ядро Bitrix и модули transformer, transformercontroller."
    [conv.install]="Установить"
    [conv.delete]="Удалить"
    [conv.choose]="Для какого сайта выполнить действие"
    [conv.action_install]="установку"
    [conv.action_delete]="удаление"
    [conv.confirm]="Выполнить «%s» сервера конвертации для %s?"
    [ext.postgres]="PostgreSQL — база данных для портала Bitrix (пресеты под объём RAM)"
    [postgres.title]="Меню → PostgreSQL"
    [postgres.note]="Ставится PostgreSQL из репозитория Debian и расширение pgsql для PHP. База создаётся с LC_CTYPE=C.UTF-8 (TEMPLATE template0), включается pgcrypto, вход — по паролю."
    [postgres.preset_note]="Параметры postgresql.conf подбираются по объёму RAM: shared_buffers ≈ 25%, effective_cache_size ≈ 75%, work_mem — с учётом max_connections."
    [postgres.install]="Установить PostgreSQL"
    [postgres.delete]="Удалить PostgreSQL"
    [postgres.delete_warning]="Внимание: при удалении пропадут ВСЕ базы данных PostgreSQL, включая созданные вручную."
    [postgres.confirm_install]="Установить PostgreSQL и создать базу %s для портала?"
    [postgres.confirm_delete]="Удалить PostgreSQL вместе со всеми базами данных?"
    [ext.restore]="Скрипт восстановления restore.php (разместить по запросу / удалить)"
    [restore.title]="Меню → Скрипт восстановления портала (restore.php)"
    [restore.note]="restore.php разворачивает архив резервной копии на сервере и поэтому опасен."
    [restore.note2]="В проекте он не хранится и при создании сайта не копируется: размещайте его только на время восстановления и сразу удаляйте после."
    [restore.place]="Разместить restore.php в каталоге сайта"
    [restore.remove]="Удалить restore.php из каталога сайта"
    [restore.choose]="Для какого сайта выполнить действие"
    [restore.confirm_place]="Разместить restore.php в каталоге сайта %s? После восстановления его нужно удалить!"
    [restore.confirm_remove]="Удалить restore.php из каталога сайта %s?"
    [restore.action_place]="размещение"
    [restore.action_remove]="удаление"
    [ext.apps_cms]="Приложения для CMS Bitrix — pandoc, PDF (wkhtmltopdf/weasyprint)"
    [ext.apps_b24]="Приложения для CRM / Битрикс24 — документы + OCR (tesseract)"
    [ext.memcached]="memcached — кэш в памяти + PHP-расширение (установить/удалить)"
    [apps.shared_in_use]="Общие пакеты используются группой Битрикс24. Сначала удалите её отдельные приложения."
    [apps.nothing_to_remove]="Нет установленных пакетов для удаления в этой группе."
    [apps.unavailable]="Нет доступных кандидатов APT: %s"
    [apps.failed]="Ошибка операции с приложениями (Ansible, код %s)."
    [apps.verified]="Проверены установленные пакеты: %s"
    [apps.title_cms]="Меню → Приложения для CMS Bitrix"
    [apps.title_b24]="Меню → Приложения для CRM / Битрикс24"
    [apps.note]="Пакеты берутся из стандартного репозитория Debian: ставятся только те, что в нём есть, отсутствующие пропускаются."
    [apps.cms_list]="Состав: pandoc (конвертация документов), wkhtmltopdf или weasyprint (HTML → PDF)."
    [apps.b24_list]="Состав: pandoc, wkhtmltopdf или weasyprint (PDF счетов и документов), tesseract-ocr + tesseract-ocr-rus (распознавание сканов)."
    [apps.install]="Установить"
    [apps.delete]="Удалить"
    [apps.confirm_install]="Установить приложения группы «%s»?"
    [apps.confirm_delete]="Удалить приложения группы «%s» (вместе с зависимостями)?"
    [apps.nothing_found]="В подключённых репозиториях не найдено ни одного пакета из этого набора."
    [apps.unknown_group]="Ошибка: неизвестная группа приложений: %s"
    [apps.group_cms]="CMS Bitrix"
    [apps.group_b24]="CRM / Битрикс24"
    [memcached.title]="Меню → memcached"
    [memcached.note]="Ставится сервер memcached и PHP-расширение memcached для активной версии PHP; модуль включается для CLI и Apache."
    [memcached.listening]="Проверка после установки: printf 'version\r\n' | nc 127.0.0.1 11211"
    [memcached.install]="Установить memcached и расширение PHP"
    [memcached.delete]="Удалить memcached и расширение PHP"
    [memcached.confirm_install]="Установить memcached и включить расширение PHP memcached?"
    [memcached.confirm_delete]="Удалить memcached и расширение PHP memcached?"

    # Сервер, обновления
    [menu.item_hostname]="Имя хоста сервера: %s"
    [hostname.title]="Меню → Имя хоста сервера"
    [hostname.current]="Текущее имя хоста: %s"
    [hostname.prompt]="Новое имя хоста (FQDN или короткое имя, %s — отмена)"
    [hostname.invalid]="Недопустимое имя: разрешены латинские буквы, цифры, дефис и точки."
    [hostname.confirm]="Сменить имя хоста на «%s» и обновить /etc/hosts?"
    [hostname.done]="Имя хоста изменено: %s. Проверка: hostname -f"
    [hostname.failed]="Не удалось изменить имя хоста (hostnamectl вернул ошибку)."
    [menu.item_push]="Push&Pull: домен публикации и сертификат"
    [push.title]="Меню → Push&Pull"
    [push.status]="Сервис %s: %s; локальные порты pub %s / sub %s; конфигурация %s"
    [push.not_installed]="Push&Pull сервер не установлен (нет сервиса %s). Установите окружение заново."
    [push.check]="Проверить публикацию для сайта"
    [push.cert]="Сертификат домена публикации"
    [push.domain]="Отдельный домен публикации (nginx-конфиг)"
    [push.choose_site]="Для какого сайта проверить публикацию"
    [push.checking]="Проверка https://%s%s"
    [push.result]="https://%s%s → HTTP %s"
    [push.result_ok]="https://%s%s → HTTP %s — публикация доступна"
    [push.result_fail]="https://%s%s → HTTP %s — публикация НЕдоступна (проверьте nginx и сервис push-server)"
    [push.result_note]="Код 400 от push-server — нормальный ответ на запрос без каналов; ошибка — 000/502/503/504."
    [push.cert_info]="Сертификат %s: издатель %s, действует до %s (осталось дней: %s)"
    [push.cert_none]="Не удалось получить сертификат для %s."
    [push.cert_offer]="Выпустить/обновить сертификат Let's Encrypt для %s?"
    [push.domain_note]="Публикация push&pull идёт по HTTPS на домене сайта: nginx проксирует %s на 127.0.0.1:%s и %s на 127.0.0.1:%s. Отдельный домен нужен, если push должен быть доступен не с домена сайта."
    [push.domain_prompt]="Домен публикации push (например push.example.ru, %s — отмена)"
    [push.domain_confirm]="Создать nginx-конфиг для %s с проксированием на локальный push-server?"
    [push.domain_done]="Конфиг создан: %s. Сертификат: %s"
    [push.cert_missing]="Готового сертификата для %s нет. Укажите путь к сертификату и ключу (Enter — сертификат по умолчанию)."
    [push.cert_path_prompt]="Путь к сертификату [%s]"
    [push.key_path_prompt]="Путь к ключу [%s]"
    [push.cert_invalid]="Файл сертификата или ключа не найден — публикация не настроена."
    [push.domain_failed]="Не удалось создать конфиг публикации (см. вывод playbook)."
    [boot.first_run_title]="Первый запуск окружения: создание пула"
    [boot.first_run_intro]="Сайтов пока нет. Сначала зададим имя хоста сервера, затем создадим первый сайт (пул)."
    [boot.first_run_hostname]="Имя хоста сервера"
    [boot.first_run_site]="Создание первого сайта (пула)"
    [boot.first_run_done]="Первичная настройка завершена. Сайтов в пуле: %s"
    [boot.first_run_skip]="Пропустить мастер (создать сайт позже через пункт 2)"
    [menu.item_autoupd_on]="Включить автообновление меню (по crontab раз в сутки)"
    [menu.item_autoupd_off]="Выключить автообновление меню (включено: %s)"
    [autoupd.enabled]="Автообновление меню включено: crontab «%s», лог %s"
    [autoupd.disabled]="Автообновление меню выключено (запись удалена из crontab)."
    [autoupd.failed_on]="Не удалось включить автообновление: crontab вернул ошибку."
    [autoupd.failed_off]="Не удалось выключить автообновление: crontab вернул ошибку."
    [autoupd.no_launcher]="Внимание: /usr/local/bin/update_menu не найден — автообновление не сработает (переустановите меню)."
    [upd.confirm_pkgs]="Обновить пакеты системы (apt update && apt upgrade)?"
    [upd.confirm_menu]="Обновить меню (текущая версия сохранится в /root/backup_vm_menu)?"
    [upd.failed]="При обновлении возникла ошибка (код %s)."
    [upd.no_file]="Обновление выполнено, но файл меню не найден: %s"
    [upd.run_manual]="Запустите меню вручную: /root/menu.sh"
    [upd.restarting]="Перезапуск меню..."
    [emul.on]="Эмуляция BitrixVM включена (%s=%s)."
    [emul.off]="Эмуляция BitrixVM отключена (удалена переменная %s)."
    [action.unknown_sphinx]="Ошибка: неизвестное действие для Sphinx: %s"
    [action.unknown_netdata]="Ошибка: неизвестное действие для Netdata: %s"
    [action.unknown_conv]="Ошибка: неизвестное действие для сервера конвертации: %s"
    [action.unknown_postgres]="Ошибка: неизвестное действие для PostgreSQL: %s"
    [action.unknown_restore]="Ошибка: неизвестное действие со скриптом восстановления: %s"
    [action.unknown_memcached]="Ошибка: неизвестное действие для memcached: %s"
    [server.confirm_reboot]="Вы действительно хотите ПЕРЕЗАГРУЗИТЬ сервер? (Y/N): "
    [server.confirm_poweroff]="Вы действительно хотите ВЫКЛЮЧИТЬ сервер? (Y/N): "
    [server.enter_yn]="Введите Y или N."

    # Панель состояния
    [status.system]="Система"
    [status.system_running]="Работает"
    [status.system_degraded]="Есть сбои в службах"
    [status.system_maintenance]="Режим обслуживания"
    [status.system_starting]="Запускается"
    [status.system_stopping]="Останавливается"
    [status.system_offline]="systemd недоступен"
    [status.system_unknown]="Состояние неизвестно"
    [status.device]="Накопитель"
    [status.device_unknown]="Устройство не определено"
    [status.transport_unknown]="интерфейс неизвестен"
    [env.addon_services]="Службы дополнений:"
    [status.system_initializing]="Запускается"
    [status.services_title]=" Службы BitrixVM "
    [menu.item_disk_benchmark]="Замерить скорость диска /"
    [diskbench.title]="Последовательный замер корневой ФС"
    [diskbench.space]="Нужно 256 МиБ свободно на / и 160 МиБ в /dev/shm."
    [diskbench.tmpfs]="Для подготовки случайных данных нужен tmpfs в /dev/shm."
    [diskbench.confirm]="Записать и прочитать временный файл 128 МиБ на /?"
    [diskbench.prepare_failed]="Не удалось подготовить временные файлы для замера."
    [diskbench.write]="Запись: %s МБ/с"
    [diskbench.read]="Чтение: %s МБ/с"
    [diskbench.write_failed]="Замер записи не удался: проверьте поддержку прямого ввода-вывода и состояние ФС."
    [diskbench.read_failed]="Замер чтения не удался: проверьте поддержку прямого ввода-вывода и состояние ФС."
    [diskbench.multiple]="Под / несколько устройств: скорость относится к их общей файловой системе."
    [diskbench.visible]="Интерфейс определён по данным Linux и показан выше."
    [diskbench.profile_fast]="По скорости ближе к NVMe, быстрому SAS или массиву. Уверенность низкая: ВМ и кэш влияют на результат."
    [diskbench.profile_middle]="Скорость выше предела одиночного SATA. Возможны SAS, NVMe или массив. Уверенность низкая."
    [diskbench.profile_slow]="Скорость совместима с SATA или SAS; ограниченный NVMe тоже возможен. Однозначной оценки нет."
    [menu.item_language]="Язык меню / Menu language"
    [language.prompt]="Язык / Language: 1) Русский  2) English  3) Auto  0) Отмена: "
    [language.saved]="Язык меню сохранён."
    [language.failed]="Не удалось сохранить язык меню."
    [menu.item_diagnostics]="Диагностика служб: CPU, память, аптайм и ошибки"
    [diag.title]="Диагностика служб systemd"
    [diag.failed_units]="Сбойные units"
    [diag.no_failed]="Сбойных units нет."
    [diag.columns]="Служба                  CPU %     Память      Аптайм"
    [diag.unit_prompt]="Номер сбойного unit для просмотра последних событий [Enter — назад]: "
    [diag.no_journal]="Журнал недоступен."
    [diag.failed_count]="Сбои: %s"
    [diag.more]="Подробнее: пункт S"
    [fw.menu]="Управление фаерволом (входящие порты)"
    [fw.title]="Фаервол · nftables"
    [fw.legend]="+ открыт  - закрыт  ? неизвестно"
    [fw.scope]="Статус входящих правил IPv4/IPv6. Открытый порт доступен всем адресам; наличие службы проверяется отдельно."
    [fw.instructions]="Номер переключает порт. SSH и ping доступны только для просмотра. Для 80/443 требуется подтверждение."
    [fw.group.cms]="CMS / Битрикс24 · общие"
    [fw.group.b24]="Битрикс24 · дополнительные"
    [fw.group.other]="Служебные и локальная сеть"
    [fw.state.open]="открыт"
    [fw.state.closed]="закрыт"
    [fw.state.unknown]="неизвестно"
    [fw.rec.ssh]="SSH · необходимо для администрирования"
    [fw.rec.ping]="ICMP/ICMPv6 · диагностика и сетевой обмен"
    [fw.rec.http]="HTTP · рекомендуется, HTTP-01 и редирект на HTTPS"
    [fw.rec.https]="HTTPS · необходимо для сайта и Push через HTTPS"
    [fw.rec.xmpp]="XMPP · только при использовании старого сервиса"
    [fw.rec.xmpp_tls]="XMPP TLS · только при использовании старого сервиса"
    [fw.rec.ntlm]="NTLM HTTP · только при настроенной авторизации"
    [fw.rec.ntlm_tls]="NTLM HTTPS · только при настроенной авторизации"
    [fw.rec.push_http]="Push HTTP · старый прямой доступ; обычно достаточно 80/443"
    [fw.rec.push_https]="Push HTTPS · старый прямой доступ; обычно достаточно 443"
    [fw.rec.push_local]="Push публикация · локальная; рекомендуется закрыть"
    [fw.rec.push_sub]="Push подписка · только для доверенного балансера; публично закрыть"
    [fw.rec.push_pub]="Push публикация · только для доверенного балансера; публично закрыть"
    [fw.rec.netdata]="Netdata · прямой доступ опционален; рекомендуется HTTPS /netdata/"
    [fw.rec.dhcp_server]="DHCP сервер · только локальная сеть; публично закрыть"
    [fw.rec.dhcp_client]="DHCP клиент · только локальная сеть; публично закрыть"
    [fw.rec.netbios]="NetBIOS · только локальная сеть; публично закрыть"
    [fw.rec.smb]="SMB · только локальная сеть; публично закрыть"
    [fw.rec.mdns]="mDNS · только локальная сеть; публично закрыть"
    [fw.rec.ssdp]="SSDP · только локальная сеть; публично закрыть"
    [fw.critical.80]="80/tcp — ключевой порт. Закрытие отключит HTTP, перенаправление на HTTPS и проверку Let's Encrypt HTTP-01."
    [fw.critical.443]="443/tcp — ключевой порт. Закрытие сделает HTTPS-сайты и Push через HTTPS недоступными для новых подключений."
    [fw.confirm]="Изменить %s на состояние «%s»?"
    [fw.changed]="%s — %s. Правила применены и сохранены."
    [fw.backup]="Резервная копия: %s"
    [fw.failed]="Ошибка изменения фаервола."
    [fw.unavailable]="Состояние не определено. Проверьте nft list ruleset и /etc/nftables.conf."
    [menu.item_pool]="Привязать домен к основному порталу"
    [pool.title]="Мастер домена основного портала"
    [pool.domain]="Домен портала [%s]: "
    [pool.www]="Включить www.%s в сертификат и привязку?"
    [pool.email]="E-mail для Let’s Encrypt [Enter — без e-mail]: "
    [pool.confirm]="Привязать %s к существующему порталу %s и настроить HTTPS?"
    [pool.current]="Основной домен: %s"
    [pool.ok]="Домен, сертификат и маршруты Push&Pull проверены."
    [pool.fail]="Привязка не завершилась. Подробности выше."
    [pool.use_wizard]="Задайте домен основного портала через мастер B."
    [push.local_http]="Локальный издатель Push&Pull (127.0.0.1:8895): HTTP %s"
    [status.title]=" Состояние сервера "
    [status.load]="Загрузка"
    [status.mem]="Память"
    [status.disk]="ФС /"
    [status.uptime]="Аптайм"
    [status.interfaces]="Сетевые интерфейсы и IP:\n"

    # Панель «Установлено»
    [env.title]=" Установлено "
    [env.sites]="Сайты (%s)"
    [env.ssl_days]="SSL %s дн."
    [env.no_ssl]="без SSL"
    [env.and_more]="… и ещё %s"
    [env.no_sites]="сайтов нет"
    [env.addons_none]="Дополнения не установлены"
    [env.netdata_stats]="Статистика Netdata: %s — нагрузка CPU, память, диск, сеть в реальном времени"
    [env.default]="default"
)

# -------------------------------------------------------------- английский ---
declare -A MSG_EN=(

    [common.yes]="yes"
    [common.no]="no"
    [common.na]="n/a"
    [common.unknown]="unknown"
    [common.undefined]="not detected"
    [common.cancelled]="Cancelled."
    [common.enter_command]="Enter command:"
    [common.press_enter]="Press Enter to return to the menu. "
    [common.back_main]="Back to the main menu"
    [common.back]="Back"
    [common.check_params]="Check the parameters:"
    [common.vendor_checksum]="Error: SHA256 mismatch for %s"
    [common.invalid_email]="Error: invalid e-mail address."
    [common.unknown_command]="Error: unknown command \"%s\". Type H for help."
    [common.unknown_command_short]="Error: unknown command."
    [common.confirm_default]="Perform the action?"
    [common.need_root]="Error: the menu must be run as root."
    [common.need_root_hint]="Use: sudo /root/menu.sh"
    [tracker.logs]="Operation logs: %s"
    [tracker.log_error]="Failed to write logs: %s"
    [tracker.failed]="Operation failed (exit code %s). Details: %s"
    [tracker.done]="Operation completed. Warnings and skips: %s"
    [common.cancel_hint]="0 — cancel"
    [common.gb]="GB"
    [common.dhms]="%dd %dh %dm"
    [common.hm]="%dh %dm"
    [common.m]="%dm"

    [boot.unsupported]="Warning: this menu is designed for Debian 12 and Debian 13."
    [boot.current_os]="Current OS: %s %s."
    [boot.continue]="Continuing in 5 seconds..."

    [menu.tagline]="— Bitrix environment management"
    [menu.label_os]="OS:"
    [menu.services]="Services:"
    [menu.section_sites]="Sites"
    [menu.section_access]="Access and security"
    [menu.section_env]="Environment"
    [menu.section_server]="Server"
    [menu.item_sites]="List sites"
    [menu.item_sites_hint]="(directories, type, HTTPS, document root)"
    [menu.item_add]="Create a site"
    [menu.item_add_hint]="(own core or links to a shared core)"
    [menu.item_delete]="Delete a site"
    [menu.item_delete_hint]="(directory, configuration, database)"
    [menu.item_ssl]="Issue a Let's Encrypt certificate for a site"
    [menu.item_redirect]="Enable or disable HTTP → HTTPS redirect"
    [menu.item_php]="Change the PHP version"
    [menu.item_php_hint]="(current: %s)"
    [menu.item_smtp]="Configure SMTP for outgoing mail"
    [menu.item_addons]="Install or remove add-ons"
    [menu.item_addons_hint]="(Sphinx, converter, Netdata, PostgreSQL, restore.php)"
    [menu.item_emulate_on]="Enable BitrixVM emulation (variable %s)"
    [menu.item_emulate_off]="Disable BitrixVM emulation (current version: %s)"
    [menu.item_update_pkgs]="Update system packages"
    [menu.item_update_pkgs_hint]="(apt update && apt upgrade)"
    [menu.item_reboot]="Reboot the server"
    [menu.item_poweroff]="Shut down the server"
    [menu.item_menu_new]="Update the menu to the new version"
    [menu.item_menu_current]="Update the menu"
    [menu.item_menu_current_hint]="(reinstall the current version)"
    [menu.item_help]="Detailed help on the menu items"
    [menu.item_exit]="Exit"
    [menu.new_version]="\e[33m
          A new Debian BitrixVM menu version is available.
          Current version: %s → new: %s
          Link: \e]8;;%s\a%s\e]8;;\a
          Update: run \"update_menu\" or choose item \"U\" in the menu.\n\e[0m"
    [menu.update_action]="Menu update available: run \"update_menu\" or choose item \"U\"."

    [sites.in_path]="Sites in %s:"
    [sites.col_dir]="Site directory"
    [sites.col_type]="Type"
    [sites.col_default]="Default"
    [sites.col_https]="HTTPS"
    [sites.col_docroot]="Document root"
    [sites.none]="No sites found."
    [sites.none_in]="No sites found in %s."
    [sites.type_note]="Type: full — the site has its own core, link — symbolic links to a shared core."
    [sites.choose_default]="Choose a site"
    [sites.choose_suffix]="%s (number, %s): "
    [sites.invalid_number]="Error: invalid number."

    [add.title]="Menu → Create site"
    [add.domain_prompt]="Site domain (for example, example.com; %s): "
    [add.invalid_domain]="Error: invalid domain. Example: example.com"
    [add.dir_exists]="Error: directory %s already exists."
    [add.mode_title]="Creation mode:"
    [add.mode_full]="full — a separate Bitrix core inside the site directory (for a new site)"
    [add.mode_link]="link — symbolic links to the core of an existing site (multi-site)"
    [add.mode_prompt]="Choose the mode [1]: "
    [add.source_prompt]="Path to the source site with the core [%s]: "
    [add.no_bitrix]="Error: %s has no bitrix directory."
    [add.db_name_prompt]="Database name [%s]: "
    [add.db_user_prompt]="Database user [%s]: "
    [add.db_exists]="Error: database %s already exists."
    [add.user_exists]="Error: MySQL user %s already exists."
    [add.confirm_ssl]="Issue a Let's Encrypt certificate after creating the site?"
    [add.confirm_www]="Issue the certificate for www.%s as well?"
    [add.confirm_redirect]="Enable HTTP → HTTPS redirect?"
    [add.param_domain]="Domain:"
    [add.param_mode]="Mode:"
    [add.param_core]="Site core:"
    [add.param_db]="Database:"
    [add.param_db_value]="%s (user %s)"
    [add.param_ssl]="Let's Encrypt:"
    [add.param_ssl_value]="%s"
    [add.param_ssl_value_full]="%s (%s, www: %s)"
    [add.param_redirect]="HTTPS redirect:"
    [add.confirm_create]="Create the site %s?"

    [del.title]="Menu → Delete site"
    [del.warning]="The site directory, Nginx/Apache configurations and (in full mode) the database will be deleted."
    [del.choose]="Which site to delete"
    [del.param_site]="Site:"
    [del.param_dir]="Directory:"
    [del.param_type]="Type:"
    [del.param_db]="Database:"
    [del.param_db_value]="%s (user %s)"
    [del.confirm_prompt]="To confirm, type the site name (%s): "

    [le.title]="Menu → Let's Encrypt certificate"
    [le.http01]="The certificate is issued over HTTP-01: the domain must already point to this server and port 80 must be reachable from outside."
    [le.choose]="For which site to issue the certificate"
    [le.email_prompt]="E-mail for Let's Encrypt: "
    [le.confirm]="Issue a certificate for %s?"

    [redir.title]="Menu → HTTP → HTTPS redirect"
    [redir.choose]="For which site to change the redirect"
    [redir.enabled]="The redirect is currently ENABLED."
    [redir.disabled]="The redirect is currently DISABLED."
    [redir.confirm_disable]="Disable the HTTP → HTTPS redirect for %s?"
    [redir.confirm_enable]="Enable the HTTP → HTTPS redirect for %s?"

    [php.title]="Menu → Change PHP version"
    [php.current]="Current PHP version: %s"
    [php.available]="PHP versions available for installation:"
    [php.cant_list]="Could not get the list of PHP versions (apt-cache search)."
    [php.check_repo]="Make sure the deb.sury.org repository is configured."
    [php.version_prompt]="Enter the PHP version to install (for example, 8.3; %s): "
    [php.unsupported]="Error: version %s is not supported by the menu (available: %s)."
    [php.unavailable]="Error: PHP %s is not available in the configured repositories."
    [php.confirm]="Install PHP %s and switch Apache to it?"
    [php.no_version]="Error: PHP version is not specified."
    [php.no_repo]="Error: the deb.sury.org repository is not configured (/etc/apt/sources.list.d/sury-php.list)."
    [php.install_env]="Install the environment with install_full_environment.sh."
    [php.installing]="Installing PHP %s..."
    [php.install_failed]="Error: failed to install PHP %s."
    [php.cant_download_configs]="Warning: could not download the Bitrix configuration (debian.zip)."
    [php.cant_enable_mod]="Error: failed to enable mod_php %s for Apache."
    [php.done]="Done. Active PHP version: %s."

    [smtp.title]="Menu → SMTP"
    [smtp.item_site]="Configure or update an SMTP account for a site"
    [smtp.item_default]="Configure the shared default account (used when a site has no account)"
    [smtp.item_show]="Show saved accounts"
    [smtp.saved]="Saved SMTP accounts (%s):"
    [smtp.no_file]="File not found. No accounts have been configured yet."
    [smtp.no_accounts]="No accounts found."
    [smtp.configure_title]="Menu → SMTP → Configure account"
    [smtp.choose_site]="For which site to configure SMTP"
    [smtp.account]="Account: %s"
    [smtp.account_note]="(this name must match the site domain: Apache passes it to msmtp-wrapper)"
    [smtp.host_prompt]="SMTP server (for example, smtp.example.com): "
    [smtp.port_prompt]="SMTP port [587]: "
    [smtp.from_prompt]="Sender address [%s]: "
    [smtp.confirm_auth]="Does the SMTP server require authentication?"
    [smtp.auth_method_prompt]="Authentication method (auto/plain/login/cram-md5) [auto]: "
    [smtp.login_prompt]="Login: "
    [smtp.password_prompt]="Password: "
    [smtp.confirm_tls]="Use TLS?"
    [smtp.param_account]="Account:"
    [smtp.param_server]="Server:"
    [smtp.param_from]="From:"
    [smtp.param_auth]="Authentication:"
    [smtp.param_auth_on]="enabled (login %s, method %s)"
    [smtp.param_auth_off]="disabled"
    [smtp.param_tls]="TLS:"
    [smtp.confirm_save]="Save the SMTP settings?"

    [ext.status_installed]="installed"
    [ext.status_absent]="not installed"
    [ext.status_partial]="partially installed"
    [ext.status_service]="installed · %s"
    [ext.status_conversion]="installed · Transformer %s / RabbitMQ %s"
    [ext.status_packages]="%s of %s installed"
    [ext.status_restore]="deployed on %s sites"
    [conv.ready]="The conversion server is configured."
    [conv.pending]="Conversion dependencies are ready. Install or restore Bitrix with transformer and transformercontroller, then repeat 8 → 2 → 1."
    [conv.await_portal]="awaiting Bitrix"
    [conv.await_config]="awaiting setup"
    [conv.worker_failed]="Worker is not running. Check systemctl status transformer and journalctl -u transformer."
    [conv.failed]="The conversion operation failed (Ansible exit code %s)."
    [ext.title]="Additional components"
    [ext.sphinx]="Sphinx — full-text search (package %s)"
    [ext.converter]="File conversion server (LibreOffice + RabbitMQ + transformer)"
    [ext.netdata]="Netdata — server resource monitoring"
    [sphinx.ready]="Sphinx is installed, running and responded to the health check."
    [sphinx.failed]="The Sphinx operation failed (Ansible exit code %s)."
    [sphinx.title]="Menu → Sphinx (full-text search)"
    [sphinx.install]="Install Sphinx"
    [sphinx.delete]="Remove Sphinx"
    [sphinx.confirm_install]="Install Sphinx (%s)?"
    [sphinx.confirm_delete]="Remove Sphinx?"
    [netdata.title]="Menu → Netdata (monitoring)"
    [netdata.install]="Install Netdata"
    [netdata.delete]="Remove Netdata"
    [netdata.confirm_install]="Install Netdata?"
    [netdata.confirm_delete]="Remove Netdata?"
    [conv.title]="Menu → File conversion server"
    [conv.note]="Components: LibreOffice, RabbitMQ, transformer (file processing service)."
    [conv.need_site]="The worker requires the Bitrix core and transformer, transformercontroller modules."
    [conv.install]="Install"
    [conv.delete]="Remove"
    [conv.choose]="For which site to perform the action"
    [conv.action_install]="install"
    [conv.action_delete]="removal"
    [conv.confirm]="Perform the «%s» of the conversion server for %s?"
    [ext.postgres]="PostgreSQL — database for a Bitrix portal (RAM-based presets)"
    [postgres.title]="Menu → PostgreSQL"
    [postgres.note]="Installs PostgreSQL from the Debian repository and the PHP pgsql extension. The database is created with LC_CTYPE=C.UTF-8 (TEMPLATE template0), pgcrypto is enabled, authentication is password-based."
    [postgres.preset_note]="postgresql.conf settings are selected by the amount of RAM: shared_buffers ≈ 25%, effective_cache_size ≈ 75%, work_mem is balanced against max_connections."
    [postgres.install]="Install PostgreSQL"
    [postgres.delete]="Remove PostgreSQL"
    [postgres.delete_warning]="Warning: removing PostgreSQL deletes ALL PostgreSQL databases, including manually created ones."
    [postgres.confirm_install]="Install PostgreSQL and create the %s database for the portal?"
    [postgres.confirm_delete]="Remove PostgreSQL together with all its databases?"
    [ext.restore]="Restore script restore.php (place on demand / remove)"
    [restore.title]="Menu → Portal restore script (restore.php)"
    [restore.note]="restore.php deploys a backup archive on the server, which makes it dangerous."
    [restore.note2]="It is not stored in the project and is not copied when a site is created: place it only for the duration of a restore and delete it right after."
    [restore.place]="Place restore.php into the site directory"
    [restore.remove]="Remove restore.php from the site directory"
    [restore.choose]="For which site to perform the action"
    [restore.confirm_place]="Place restore.php into the site directory %s? It must be deleted after the restore!"
    [restore.confirm_remove]="Remove restore.php from the site directory %s?"
    [restore.action_place]="placement"
    [restore.action_remove]="removal"
    [ext.apps_cms]="Applications for Bitrix CMS — pandoc, PDF (wkhtmltopdf/weasyprint)"
    [ext.apps_b24]="Applications for CRM / Bitrix24 — documents + OCR (tesseract)"
    [ext.memcached]="memcached — in-memory cache + PHP extension (install/remove)"
    [apps.shared_in_use]="Bitrix24 still uses the shared packages. Remove its group-specific applications first."
    [apps.nothing_to_remove]="This group has no installed packages to remove."
    [apps.unavailable]="No APT candidates: %s"
    [apps.failed]="The application operation failed (Ansible exit code %s)."
    [apps.verified]="Verified installed packages: %s"
    [apps.title_cms]="Menu → Applications for Bitrix CMS"
    [apps.title_b24]="Menu → Applications for CRM / Bitrix24"
    [apps.note]="Packages come from the standard Debian repository: only available ones are installed, missing ones are skipped."
    [apps.cms_list]="Includes: pandoc (document conversion), wkhtmltopdf or weasyprint (HTML → PDF)."
    [apps.b24_list]="Includes: pandoc, wkhtmltopdf or weasyprint (invoice and document PDF), tesseract-ocr + tesseract-ocr-rus (scan recognition)."
    [apps.install]="Install"
    [apps.delete]="Remove"
    [apps.confirm_install]="Install the «%s» application set?"
    [apps.confirm_delete]="Remove the «%s» applications (with dependencies)?"
    [apps.nothing_found]="None of these packages were found in the configured repositories."
    [apps.unknown_group]="Error: unknown application group: %s"
    [apps.group_cms]="Bitrix CMS"
    [apps.group_b24]="CRM / Bitrix24"
    [memcached.title]="Menu → memcached"
    [memcached.note]="Installs the memcached server and the PHP memcached extension for the active PHP version; the module is enabled for CLI and Apache."
    [memcached.listening]="Check after installation: printf 'version\r\n' | nc 127.0.0.1 11211"
    [memcached.install]="Install memcached and the PHP extension"
    [memcached.delete]="Remove memcached and the PHP extension"
    [memcached.confirm_install]="Install memcached and enable the PHP memcached extension?"
    [memcached.confirm_delete]="Remove memcached and the PHP memcached extension?"

    [menu.item_hostname]="Server hostname: %s"
    [hostname.title]="Menu → Server hostname"
    [hostname.current]="Current hostname: %s"
    [hostname.prompt]="New hostname (FQDN or short name, %s — cancel)"
    [hostname.invalid]="Invalid name: latin letters, digits, hyphen and dots are allowed."
    [hostname.confirm]="Change the hostname to «%s» and update /etc/hosts?"
    [hostname.done]="Hostname changed: %s. Check: hostname -f"
    [hostname.failed]="Failed to change the hostname (hostnamectl returned an error)."
    [menu.item_push]="Push&Pull: publication domain and certificate"
    [push.title]="Menu → Push&Pull"
    [push.status]="Service %s: %s; local ports pub %s / sub %s; config %s"
    [push.not_installed]="Push&Pull server is not installed (no %s service). Reinstall the environment."
    [push.check]="Check publication for a site"
    [push.cert]="Certificate of the publication domain"
    [push.domain]="Separate publication domain (nginx config)"
    [push.choose_site]="For which site to check the publication"
    [push.checking]="Checking https://%s%s"
    [push.result]="https://%s%s → HTTP %s"
    [push.result_ok]="https://%s%s → HTTP %s — publication is available"
    [push.result_fail]="https://%s%s → HTTP %s — publication is NOT available (check nginx and the push-server service)"
    [push.result_note]="HTTP 400 from push-server is a normal reply to a request without channels; an error is 000/502/503/504."
    [push.cert_info]="Certificate %s: issuer %s, valid until %s (days left: %s)"
    [push.cert_none]="Could not read the certificate for %s."
    [push.cert_offer]="Issue/renew a Let's Encrypt certificate for %s?"
    [push.domain_note]="Push&Pull is published over HTTPS on the site domain: nginx proxies %s to 127.0.0.1:%s and %s to 127.0.0.1:%s. A separate domain is needed when push must be reachable outside the site domain."
    [push.domain_prompt]="Push publication domain (e.g. push.example.ru, %s — cancel)"
    [push.domain_confirm]="Create an nginx config for %s proxying to the local push-server?"
    [push.domain_done]="Config created: %s. Certificate: %s"
    [push.cert_missing]="No ready certificate for %s. Enter certificate and key paths (Enter — default certificate)."
    [push.cert_path_prompt]="Certificate path [%s]"
    [push.key_path_prompt]="Key path [%s]"
    [push.cert_invalid]="Certificate or key file not found — publication was not configured."
    [push.domain_failed]="Failed to create the publication config (see playbook output)."
    [boot.first_run_title]="First run: creating the pool"
    [boot.first_run_intro]="There are no sites yet. First we set the server hostname, then create the first site (pool)."
    [boot.first_run_hostname]="Server hostname"
    [boot.first_run_site]="Creating the first site (pool)"
    [boot.first_run_done]="Initial setup finished. Sites in the pool: %s"
    [boot.first_run_skip]="Skip the wizard (create a site later via item 2)"
    [menu.item_autoupd_on]="Enable menu auto-update (daily via crontab)"
    [menu.item_autoupd_off]="Disable menu auto-update (enabled: %s)"
    [autoupd.enabled]="Menu auto-update enabled: crontab «%s», log %s"
    [autoupd.disabled]="Menu auto-update disabled (crontab entry removed)."
    [autoupd.failed_on]="Failed to enable auto-update: crontab returned an error."
    [autoupd.failed_off]="Failed to disable auto-update: crontab returned an error."
    [autoupd.no_launcher]="Warning: /usr/local/bin/update_menu not found — auto-update will not run (reinstall the menu)."
    [upd.confirm_pkgs]="Update system packages (apt update && apt upgrade)?"
    [upd.confirm_menu]="Update the menu (the current version will be backed up to /root/backup_vm_menu)?"
    [upd.failed]="An error occurred during the update (code %s)."
    [upd.no_file]="Update finished, but the menu file was not found: %s"
    [upd.run_manual]="Start the menu manually: /root/menu.sh"
    [upd.restarting]="Restarting the menu..."
    [emul.on]="BitrixVM emulation enabled (%s=%s)."
    [emul.off]="BitrixVM emulation disabled (variable %s removed)."
    [action.unknown_sphinx]="Error: unknown action for Sphinx: %s"
    [action.unknown_netdata]="Error: unknown action for Netdata: %s"
    [action.unknown_conv]="Error: unknown action for the conversion server: %s"
    [action.unknown_postgres]="Error: unknown action for PostgreSQL: %s"
    [action.unknown_restore]="Error: unknown action for the restore script: %s"
    [action.unknown_memcached]="Error: unknown action for memcached: %s"
    [server.confirm_reboot]="Do you really want to RESTART the server? (Y/N): "
    [server.confirm_poweroff]="Do you really want to SHUT DOWN the server? (Y/N): "
    [server.enter_yn]="Please enter Y or N."

    [status.system]="System"
    [status.system_running]="Running"
    [status.system_degraded]="Units have failed"
    [status.system_maintenance]="Maintenance mode"
    [status.system_starting]="Starting"
    [status.system_stopping]="Stopping"
    [status.system_offline]="systemd unavailable"
    [status.system_unknown]="Status unknown"
    [status.device]="Device"
    [status.device_unknown]="Device unavailable"
    [status.transport_unknown]="interface unknown"
    [env.addon_services]="Add-on services:"
    [status.system_initializing]="Starting"
    [status.services_title]=" BitrixVM services "
    [menu.item_disk_benchmark]="Measure root disk speed"
    [diskbench.title]="Sequential root filesystem benchmark"
    [diskbench.space]="Requires 256 MiB free on / and 160 MiB in /dev/shm."
    [diskbench.tmpfs]="Preparing random data requires tmpfs at /dev/shm."
    [diskbench.confirm]="Write and read a temporary 128 MiB file on /?"
    [diskbench.prepare_failed]="Could not prepare the temporary benchmark files."
    [diskbench.write]="Write: %s MB/s"
    [diskbench.read]="Read: %s MB/s"
    [diskbench.write_failed]="Write benchmark failed. Check direct I/O support and filesystem state."
    [diskbench.read_failed]="Read benchmark failed. Check direct I/O support and filesystem state."
    [diskbench.multiple]="Several devices back /. This is their combined filesystem throughput."
    [diskbench.visible]="Linux identified the interface shown above."
    [diskbench.profile_fast]="Throughput resembles NVMe, fast SAS or an array. Low confidence: virtualization and caching affect results."
    [diskbench.profile_middle]="Throughput exceeds a single SATA link. SAS, NVMe or an array are possible. Confidence is low."
    [diskbench.profile_slow]="Throughput fits SATA or SAS; a limited NVMe device is also possible. No single type can be inferred."
    [menu.item_language]="Menu language / Язык меню"
    [language.prompt]="Language / Язык: 1) Русский  2) English  3) Auto  0) Cancel: "
    [language.saved]="Menu language saved."
    [language.failed]="Could not save the menu language."
    [menu.item_diagnostics]="Service diagnostics: CPU, memory, uptime and failures"
    [diag.title]="systemd service diagnostics"
    [diag.failed_units]="Failed units"
    [diag.no_failed]="No failed units."
    [diag.columns]="Service                 CPU %     Memory      Uptime"
    [diag.unit_prompt]="Failed unit number to show recent events [Enter to go back]: "
    [diag.no_journal]="Journal unavailable."
    [diag.failed_count]="Failed units: %s"
    [diag.more]="Details: item S"
    [fw.menu]="Manage firewall (incoming ports)"
    [fw.title]="Firewall · nftables"
    [fw.legend]="+ open  - closed  ? unknown"
    [fw.scope]="IPv4/IPv6 input rules. An open port allows all addresses; service availability is checked separately."
    [fw.instructions]="Enter a number to toggle a port. SSH and ping are read-only. Ports 80/443 require confirmation."
    [fw.group.cms]="CMS / Bitrix24 · shared"
    [fw.group.b24]="Bitrix24 · additional"
    [fw.group.other]="System and local network"
    [fw.state.open]="open"
    [fw.state.closed]="closed"
    [fw.state.unknown]="unknown"
    [fw.rec.ssh]="SSH · required for administration"
    [fw.rec.ping]="ICMP/ICMPv6 · diagnostics and network functions"
    [fw.rec.http]="HTTP · recommended, HTTP-01 and HTTPS redirects"
    [fw.rec.https]="HTTPS · required for websites and HTTPS Push"
    [fw.rec.xmpp]="XMPP · only when using the legacy service"
    [fw.rec.xmpp_tls]="XMPP TLS · only when using the legacy service"
    [fw.rec.ntlm]="NTLM HTTP · only when authentication is configured"
    [fw.rec.ntlm_tls]="NTLM HTTPS · only when authentication is configured"
    [fw.rec.push_http]="Push HTTP · legacy direct access; 80/443 usually suffice"
    [fw.rec.push_https]="Push HTTPS · legacy direct access; 443 usually suffices"
    [fw.rec.push_local]="Push publishing · local only; keep closed"
    [fw.rec.push_sub]="Push subscription · trusted balancer only; keep closed publicly"
    [fw.rec.push_pub]="Push publishing · trusted balancer only; keep closed publicly"
    [fw.rec.netdata]="Netdata · optional direct access; prefer HTTPS /netdata/"
    [fw.rec.dhcp_server]="DHCP server · local network only; keep closed publicly"
    [fw.rec.dhcp_client]="DHCP client · local network only; keep closed publicly"
    [fw.rec.netbios]="NetBIOS · local network only; keep closed publicly"
    [fw.rec.smb]="SMB · local network only; keep closed publicly"
    [fw.rec.mdns]="mDNS · local network only; keep closed publicly"
    [fw.rec.ssdp]="SSDP · local network only; keep closed publicly"
    [fw.critical.80]="80/tcp is critical. Closing it disables HTTP, HTTPS redirects and Let's Encrypt HTTP-01 validation."
    [fw.critical.443]="443/tcp is critical. Closing it prevents new HTTPS website and Push connections."
    [fw.confirm]="Change %s to %s?"
    [fw.changed]="%s — %s. Rules applied and saved."
    [fw.backup]="Backup: %s"
    [fw.failed]="Firewall change failed."
    [fw.unavailable]="State unknown. Check nft list ruleset and /etc/nftables.conf."
    [menu.item_pool]="Bind a domain to the primary portal"
    [pool.title]="Primary portal domain setup"
    [pool.domain]="Portal domain [%s]: "
    [pool.www]="Include www.%s in the binding and certificate?"
    [pool.email]="Let’s Encrypt email [Enter for no email]: "
    [pool.confirm]="Bind %s to the existing portal %s and configure HTTPS?"
    [pool.current]="Primary domain: %s"
    [pool.ok]="Domain, certificate and Push&Pull routes verified."
    [pool.fail]="Binding did not complete. See the output above."
    [pool.use_wizard]="Set the primary portal domain with wizard B."
    [push.local_http]="Local Push&Pull publisher (127.0.0.1:8895): HTTP %s"
    [status.title]=" Server status "
    [status.load]="Load"
    [status.mem]="Memory"
    [status.disk]="FS /"
    [status.uptime]="Uptime"
    [status.interfaces]="Network interfaces and IPs:\n"

    [env.title]=" Installed "
    [env.sites]="Sites (%s)"
    [env.ssl_days]="SSL %s d"
    [env.no_ssl]="no SSL"
    [env.and_more]="… and %s more"
    [env.no_sites]="no sites"
    [env.addons_none]="No add-ons installed"
    [env.netdata_stats]="Netdata dashboard: %s — live CPU, memory, disk and network metrics"
    [env.default]="default"
)

# Текст справки (пункт H).
function i18n_help_text() {
    if [ "${BS_MENU_LANG_CURRENT:-en}" = "ru" ]; then
        cat <<'HELP'

   Справка по меню Debian BitrixVM
   ==============================

   САЙТЫ
   1) Список сайтов — каталоги в /var/www/html, тип (full/link), признак
      «сайт по умолчанию», наличие HTTPS-редиректа и полный путь к document root.
      full — у сайта собственное ядро Bitrix; link — символические ссылки на
      общее ядро (каталоги local, bitrix, upload, images).

   2) Создать сайт — создаёт каталог, конфигурации Nginx и Apache, при режиме full
      базу данных и пользователя MySQL, генерирует .settings.php и dbconn.php,
      при необходимости переводит агенты Bitrix на CRON и выпускает сертификат.

   3) Удалить сайт — удаляет каталог сайта, конфигурации Nginx/Apache, а для
      режима full — базу данных и пользователя MySQL. Требуется ввести имя сайта.

   ДОСТУП И БЕЗОПАСНОСТЬ
   4) Сертификат Let's Encrypt — выпуск по HTTP-01. Домен должен указывать на
      сервер, порт 80 должен быть открыт.
   5) Редирект HTTP → HTTPS — включает или выключает перенаправление на HTTPS
      (файл-маркер .htsecure в каталоге сайта).

   ОКРУЖЕНИЕ
   6) Смена версии PHP — доустанавливает выбранную версию из репозитория
      deb.sury.org и переключает Apache и CLI (update-alternatives).
   7) SMTP — аккаунты в /var/www/html/.msmtprc. Apache передаёт имя аккаунта
      в msmtp-wrapper (обычно это домен сайта). Аккаунт default используется,
      если аккаунт сайта не найден.
   8) Дополнения — Sphinx, сервер конвертации файлов, Netdata, PostgreSQL,
      restore.php (разместить по запросу / удалить), приложения Bitrix и memcached.
   9) Эмуляция BitrixVM — переменная BITRIX_VA_VER в /etc/apache2/envvars
      (нужна некоторым решениям маркетплейса).
   10) Push&Pull — проверка публикации, просмотр сертификата и настройка
       отдельного домена.

   СКРИПТ ВОССТАНОВЛЕНИЯ restore.php
   Хранить restore.php в каталоге сайта постоянно нельзя: он разворачивает
   архив резервной копии. В проекте файла нет, при создании сайта он не
   копируется. Порядок: 8 → 5 → 1 (разместить) → восстановление портала →
   8 → 5 → 2 (удалить).

   СЕРВЕР
   A) Обновление пакетов — apt update && apt upgrade.
   R) Перезагрузка. P) Выключение. U) Обновление меню.
   C) Автообновление меню по crontab (раз в сутки): включить или выключить.
   N) Имя хоста сервера (hostnamectl + /etc/hosts).
   L) Язык меню. S) Диагностика служб. B) Домен основного портала.
   D) Замер последовательной скорости чтения и записи на корневой ФС.
   F) Фаервол — входящие порты CMS, Битрикс24 и служебные порты.
      Номер переключает порт, 80/443 требуют подтверждения, SSH и ping
      доступны только для просмотра. Правила сохраняются в /etc/nftables.conf.

   ЯЗЫК ИНТЕРФЕЙСА
   Язык выбирается по локали системы: русская локаль (ru_RU.UTF-8) — русский
   интерфейс, любая другая — английский. Принудительно:
     BS_MENU_LANG=ru /root/menu.sh
     BS_MENU_LANG=en /root/menu.sh
   либо параметр BS_MENU_LANG в config.sh (auto | ru | en).

   ШАПКА МЕНЮ
   Панель «Состояние сервера» показывает load average, загрузку CPU, память,
   диск и аптайм. Значения окрашены по порогам: до 70% — зелёный,
   70–89% — жёлтый, от 90% — красный.

   Панель «Установлено» подсказывает, что уже развёрнуто на сервере:
   сайты (тип full/link, пометка default), срок действия сертификата
   Let's Encrypt, версию и состояние push&pull и установленные дополнения
   (Sphinx, Netdata, RabbitMQ, конвертер, PostgreSQL, memcached) и их состояние.
   Сертификаты подсвечиваются по остатку дней:
   меньше 14 — красный, меньше 30 — жёлтый.

   Настройки в /root/vm_menu/bash_scripts/config.sh:
     BS_MENU_LANG           — язык интерфейса: auto (по локали), ru, en;
     BS_STATUS_PANEL        — вкл/выкл панель состояния (true/false);
     BS_STATUS_PANEL_SITES  — вкл/выкл панель «Установлено»;
     BS_STATUS_MAX_SITES    — сколько сайтов перечислять (остальные «и ещё N»);
     BS_STATUS_PANEL_WIDTH  — ширина панелей в символах;
     BS_CPU_SAMPLE_MS       — окно замера CPU в миллисекундах (0 — без замера);
     BS_USE_COLOR           — вкл/выкл цвета (можно отключить через NO_COLOR=1);
     BS_SHOW_IP_CURRENT_SERVER_IN_MENU — показывать интерфейсы и IP.

HELP
        return 0
    fi

    cat <<'HELP'

   Debian BitrixVM menu help
   =========================

   SITES
   1) List sites — directories in /var/www/html with their type (full/link),
      the "default site" flag, HTTPS redirect status and the full document root.
      full — the site has its own Bitrix core; link — symbolic links to a shared
      core (local, bitrix, upload, images directories).

   2) Create a site — creates the directory, Nginx and Apache configurations, and
      in full mode the MySQL database and user; generates .settings.php and
      dbconn.php; optionally switches Bitrix agents to CRON and issues a
      certificate.

   3) Delete a site — removes the site directory, Nginx/Apache configurations and,
      in full mode, the MySQL database and user. Typing the site name is required.

   ACCESS AND SECURITY
   4) Let's Encrypt certificate — issued over HTTP-01. The domain must point to
      the server and port 80 must be open.
   5) HTTP → HTTPS redirect — enables or disables redirection to HTTPS
      (the .htsecure marker file in the site directory).

   ENVIRONMENT
   6) Change PHP version — installs the selected version from the deb.sury.org
      repository and switches Apache and CLI (update-alternatives).
   7) SMTP — accounts in /var/www/html/.msmtprc. Apache passes the account name to
      msmtp-wrapper (usually the site domain). The default account is used when no
      account is found for the site.
   8) Add-ons — Sphinx, file conversion server, Netdata, PostgreSQL,
      restore.php (place on demand / remove), Bitrix applications and memcached.
   9) BitrixVM emulation — the BITRIX_VA_VER variable in /etc/apache2/envvars
      (required by some Marketplace solutions).
   10) Push&Pull — check publication, inspect the certificate and configure
       a separate domain.

   RESTORE SCRIPT restore.php
   restore.php must not stay in a site directory permanently: it deploys a
   backup archive. The project does not ship the file and does not copy it
   on site creation. Workflow: 8 → 5 → 1 (place) → restore the portal →
   8 → 5 → 2 (remove).

   SERVER
   A) Package update — apt update && apt upgrade.
   R) Reboot. P) Shut down. U) Menu update.
   C) Enable or disable daily menu updates via crontab.
   N) Server hostname (hostnamectl and /etc/hosts).
   L) Menu language. S) Service diagnostics. B) Primary portal domain.
   F) Firewall — CMS, Bitrix24 and system input ports. Enter a number to
      toggle a port. 80/443 require confirmation, SSH and ping are read-only.
      Rules are saved in /etc/nftables.conf.
   D) Measure sequential read and write throughput on the root filesystem.

   INTERFACE LANGUAGE
   The language follows the system locale: a Russian locale (ru_RU.UTF-8) gives the
   Russian interface, any other locale gives English. To force it:
     BS_MENU_LANG=ru /root/menu.sh
     BS_MENU_LANG=en /root/menu.sh
   or the BS_MENU_LANG parameter in config.sh (auto | ru | en).

   MENU HEADER
   The "Server status" panel shows load average, CPU usage, memory, disk and
   uptime. Values are coloured by threshold: below 70% — green, 70–89% — yellow,
   from 90% — red.

   The "Installed" panel shows what is already deployed on the server: sites
   (full/link type, default mark), Let's Encrypt certificate expiry, push&pull
   version and state, and installed add-ons with their service states (Sphinx,
   Netdata, RabbitMQ, the conversion server, PostgreSQL, memcached).
   Certificates are highlighted by days left: less than 14 — red, less than 30 —
   yellow.

   Settings in /root/vm_menu/bash_scripts/config.sh:
     BS_MENU_LANG           — interface language: auto (by locale), ru, en;
     BS_STATUS_PANEL        — enable/disable the status panel (true/false);
     BS_STATUS_PANEL_SITES  — enable/disable the "Installed" panel;
     BS_STATUS_MAX_SITES    — how many sites to list ("and N more" for the rest);
     BS_STATUS_PANEL_WIDTH  — panel width in characters;
     BS_CPU_SAMPLE_MS       — CPU sampling window in milliseconds (0 — no sampling);
     BS_USE_COLOR           — enable/disable colours (also NO_COLOR=1);
     BS_SHOW_IP_CURRENT_SERVER_IN_MENU — show interfaces and IPs.

HELP
}

# Инициализация словаря. Вызывается один раз при старте меню.
function i18n_init() {
    BS_MENU_LANG_CURRENT="$(detect_menu_lang)"
    case "$BS_MENU_LANG_CURRENT" in
        ru) MSG=()
            for _k in "${!MSG_RU[@]}"; do MSG["$_k"]="${MSG_RU[$_k]}"; done ;;
        *)  BS_MENU_LANG_CURRENT="en"
            MSG=()
            for _k in "${!MSG_EN[@]}"; do MSG["$_k"]="${MSG_EN[$_k]}"; done ;;
    esac
    unset _k
}

# Перевод по ключу: t ключ [параметры для printf]
function t() {
    local key="$1"; shift
    local msg="${MSG[$key]:-$key}"
    if (( $# > 0 )); then
        # shellcheck disable=SC2059
        printf "$msg" "$@"
    else
        printf '%s' "$msg"
    fi
}
