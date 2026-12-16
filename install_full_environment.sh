#!/usr/bin/env bash
set +x
set -euo pipefail
# Install full environment for Debian 12 / Debian 13 (основная цель — Debian 13 trixie)
# MASTER branch

# use curl
# bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)

# use wget
# bash <(wget -qO- https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/install_full_environment.sh)

# Проверка ОС и архитектуры до любых изменений
if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
  echo "Ошибка: скрипт нужно запускать от root." >&2
  exit 1
fi

if [[ ! -f /etc/os-release ]]; then
  echo "Ошибка: не удалось определить дистрибутив (/etc/os-release отсутствует)." >&2
  exit 1
fi

# shellcheck disable=SC1091
. /etc/os-release

if [[ "${ID:-}" != "debian" ]]; then
  echo "Ошибка: поддерживается только Debian 12/13. Обнаружено: ${PRETTY_NAME:-unknown}." >&2
  exit 1
fi

case "${VERSION_ID:-}" in
  12|13) ;;
  *)
    echo "Ошибка: поддерживаются Debian 12 (bookworm) и Debian 13 (trixie). Обнаружено: ${PRETTY_NAME:-unknown}." >&2
    exit 1
    ;;
esac

# Проверяем реальную доступность локали, включая значения, переданные по SSH.
current_locale="${LC_ALL:-${LC_CTYPE:-${LANG:-C}}}"
current_charmap="$(locale charmap 2>&1)" || current_charmap=""
ru_charmap="$(LC_ALL=ru_RU.UTF-8 locale charmap 2>&1)" || ru_charmap=""
if [[ "$current_charmap" != "UTF-8" ]]; then
  export LC_ALL=C.UTF-8
fi

if [[ "$(dpkg --print-architecture)" != "amd64" ]]; then
  echo "Ошибка: репозитории MySQL/Percona собраны только для amd64." >&2
  echo "Текущая архитектура: $(dpkg --print-architecture)." >&2
  exit 1
fi

# Язык диалогов выбирается отдельно от системной локали.
INSTALL_MENU_LANG="${INSTALL_MENU_LANG:-}"
if [[ -z "$INSTALL_MENU_LANG" && -t 0 ]]; then
  read -r -p "Язык установки и меню / Installer and menu language [1=Русский, 2=English, 3=Auto]: " _lang || _lang=""
  case "$_lang" in 1|ru) INSTALL_MENU_LANG=ru ;; 2|en) INSTALL_MENU_LANG=en ;; *) INSTALL_MENU_LANG=auto ;; esac
fi
INSTALL_MENU_LANG="${INSTALL_MENU_LANG:-auto}"
case "$INSTALL_MENU_LANG" in ru|en|auto) ;; *) echo "INSTALL_MENU_LANG must be ru, en or auto." >&2; exit 1 ;; esac

function install_text() {
  case "${INSTALL_MENU_LANG}:${current_locale}" in
    ru:*|auto:ru*) printf '%s' "$1" ;;
    *) printf '%s' "$2" ;;
  esac
}
export -f install_text
export INSTALL_MENU_LANG current_locale

echo "$(install_text "Текущая локаль сеанса" "Current session locale"): $current_locale"
if [[ "$ru_charmap" == "UTF-8" ]]; then
  echo "$(install_text "Локаль ru_RU.UTF-8 доступна." "The ru_RU.UTF-8 locale is available.")"
else
  echo "$(install_text "Локаль ru_RU.UTF-8 пока недоступна." "The ru_RU.UTF-8 locale is unavailable.")"
fi

SET_RUSSIAN_LOCALE=0
if [[ -t 0 ]]; then
  read -r -p "$(install_text "Сделать ru_RU.UTF-8 системной локалью? [д/Н]: " "Set ru_RU.UTF-8 as the system locale? [y/N]: ")" locale_choice || locale_choice=""
  case "$locale_choice" in
    д|Д|да|Да|ДА|y|Y|yes|YES) SET_RUSSIAN_LOCALE=1 ;;
  esac
fi

###################################################################
# Выбор СУБД: Oracle MySQL или Percona Server
###################################################################
DB_ENGINE="${DB_ENGINE:-}"
BRANCH="${BRANCH:-master}"

if [[ -z "$DB_ENGINE" ]]; then
  if [[ -t 0 ]]; then
    echo ""
    echo "$(install_text "Выберите СУБД:" "Choose a database server:")"
    echo "$(install_text "  1) MySQL 8.4 LTS (Oracle) — по умолчанию" "  1) MySQL 8.4 LTS (Oracle) — default")"
    echo "  2) Percona Server for MySQL 8.4 LTS"
    read -r -p "$(install_text "Введите 1 или 2 [1]: " "Enter 1 or 2 [1]: ")" _db_choice || _db_choice=""
    case "$_db_choice" in
      2|percona|Percona) DB_ENGINE="percona" ;;
      *) DB_ENGINE="mysql" ;;
    esac
  else
    DB_ENGINE="mysql"
  fi
fi

case "$DB_ENGINE" in
  mysql|percona) ;;
  *)
    echo "Ошибка: DB_ENGINE должен быть mysql или percona (получено: $DB_ENGINE)." >&2
    exit 1
    ;;
esac

# Если скрипт запущен из локальной копии репозитория — используем её,
# а не скачиваем vm_menu и custom_bitrix_setup.sh с GitHub.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOCAL_SOURCE=""
if [[ -f "$SCRIPT_DIR/vm_menu/bash_scripts/config.sh" &&
      -f "$SCRIPT_DIR/repositories/bitrix-gt/custom_bitrix_setup.sh" ]]; then
  LOCAL_SOURCE="$SCRIPT_DIR"
fi

echo "$(install_text "СУБД" "Database server"): $DB_ENGINE"
if [[ -n "$LOCAL_SOURCE" ]]; then
  echo "$(install_text "Источник установки: локальная копия" "Installation source: local checkout") $LOCAL_SOURCE"
else
  echo "$(install_text "Источник установки" "Installation source"): GitHub ($BRANCH)"
fi

installer_script="$(mktemp /root/.debianbitrixvm-install.XXXXXX)"
trap 'rm -f "$installer_script"' EXIT
cat > "$installer_script" <<\END
#!/usr/bin/env bash
set +x
set -euo pipefail

# Все запросы пакетов используют настройки по умолчанию. ucf отдельно
# обслуживает локально изменённый sshd_config.
export DEBIAN_FRONTEND=noninteractive UCF_FORCE_CONFFOLD=1
unset UCF_FORCE_CONFFNEW

install_log_dir="$(mktemp -d /root/bitrixvm-install.XXXXXX)"
install_log="$install_log_dir/full.log"
install_ok_log="$install_log_dir/success.log"
install_attention_log="$install_log_dir/attention.log"
(umask 077; touch "$install_log" "$install_ok_log" "$install_attention_log")
exec 3>&1 4>&2
printf '%s %s\n' "$(install_text "Журналы установки" "Installation logs")" "$install_log_dir" >&3

# stdout и stderr идут в один поток. Терминал получает только ошибки и этапы.
install_log_pipe="$install_log_dir/.stream"
mkfifo -m 600 "$install_log_pipe"
LC_ALL=C awk -v full="$install_log" -v ok="$install_ok_log" -v attention="$install_attention_log" '
    function record(file, text) {
      print text >> file
      fflush(file)
    }
    {
      record(full, $0)
      line = $0
      gsub(/\r/, "", line)
      if (line ~ /^INSTALL_STAGE |^PLAY /) task = ""
      if (line ~ /^TASK \[/) {
        task = line
        sub(/[[:space:]]+\*+$/, "", task)
      }
      if (line ~ /^skipping:|=> skipping:|^[[:space:]]*skipped:/) {
        record(attention, (task == "" ? "" : task " | ") line)
      } else if (line ~ /^\[WARNING\]|^[Ww][Aa][Rr][Nn][Ii][Nn][Gg]:|^W:|^Предупреждение:|WARNING!/) {
        record(attention, line)
      } else if (line ~ /^E:|^Err:|^curl:|^Ошибка:|^dpkg: error|^\[ERROR\]|^fatal:|^ERROR!?[:!]|^Error:|^Failed to / ||
                 line ~ /[[:space:]](failed|unreachable)=[1-9][0-9]*/ || line ~ /^INSTALL_(FAILURE|CHECK_WARNING) /) {
        record(attention, (line ~ /^fatal:/ && task != "" ? task " | " : "") line)
        # Ansible can include module arguments in the fatal payload.
        if (line ~ /^fatal:/) {
          sub(/[[:space:]]*=>.*/, "", line)
          if (task != "") line = task " | " line
        }
        sub(/^INSTALL_(FAILURE|CHECK_WARNING) /, "", line)
        gsub(/https?:\/\/[^\/@[:space:]]+@/, "[URL credentials removed]@", line)
        print line
        fflush()
      } else if (line ~ /^INSTALL_STAGE |^INSTALL_RESULT |^(ok|changed):|[[:space:]]ok=[0-9]+/) {
        record(ok, line)
        if (line ~ /[[:space:]]skipped=[1-9][0-9]*/) record(attention, line)
      }
    }
  ' <"$install_log_pipe" >&4 &
tracker_pid=$!
exec {install_log_fd}>"$install_log_pipe"
rm -f -- "$install_log_pipe"
exec >&"$install_log_fd" 2>&1
install_stage=""

finish_install() {
  local rc=$?
  trap - EXIT
  if [[ -n ${clone_dir:-} ]]; then
    rm -rf -- "$clone_dir"
  fi
  if (( rc != 0 )); then
    printf 'INSTALL_FAILURE %s (%s, %s %d). %s %s\n' \
      "$(install_text "Установка прервана" "Installation failed")" "$install_stage" \
      "$(install_text "код" "exit code")" "$rc" "$(install_text "Журнал" "Log")" "$install_log"
  fi
  exec >&3 2>&4
  exec {install_log_fd}>&-
  if ! wait "$tracker_pid"; then
    printf '%s %s\n' "$(install_text "Ошибка записи журналов" "Failed to write installation logs")" "$install_log_dir" >&2
    if (( rc == 0 )); then rc=1; fi
  fi
  exit "$rc"
}
trap finish_install EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
export PYTHONUNBUFFERED=1

install_progress() {
  install_stage="$(install_text "$1" "$2")"
  printf '%s\n' "$install_stage" >&3
  printf 'INSTALL_STAGE %s\n' "$install_stage"
}

install_result() {
  printf '%s\n' "$1" >&3
  printf 'INSTALL_RESULT %s\n' "$1"
}

###################################################################
# Функция генерации пароля
###################################################################
generate_password() {
    local length=${1:-24}
    local specials='-_+=@%.,:'
    local all_chars="abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789${specials}"

    local password=""
    local i
    for ((i = 0; i < length; i++)); do
        password+="${all_chars:RANDOM % ${#all_chars}:1}"
    done

    printf '%s' "$password"
}

export -f generate_password

BRANCH="${BRANCH:-master}"
REPO_URL="https://github.com/Bx-Project-Hub/DebianBitrixVM.git"

# Передаются из внешнего скрипта
DB_ENGINE="${DB_ENGINE:-mysql}"
LOCAL_SOURCE="${LOCAL_SOURCE:-}"
SET_RUSSIAN_LOCALE="${SET_RUSSIAN_LOCALE:-0}"

. /etc/os-release

DB_NAME="sitemanager"
DB_USER="bitrix0"

DIR_NAME_MENU="vm_menu"
DEST_DIR_MENU="/root"

FULL_PATH_MENU_FILE="$DEST_DIR_MENU/$DIR_NAME_MENU/menu.sh"

install_progress "Обновление пакетов Debian" "Updating Debian packages"
apt-get update -y
apt-get -o Dpkg::Use-Pty=0 -o Dpkg::Options::=--force-confold upgrade -y
install_progress "Установка системных зависимостей" "Installing system dependencies"
# composer здесь НЕ ставим: до подключения репозитория sury он тянет php-cli из main
# (php8.4), а после — метапакет php-cli → самую новую ветку PHP (php8.6).
# composer ставится в custom_bitrix_setup.sh после PHP нужной версии.
apt-get -o Dpkg::Use-Pty=0 -o Dpkg::Options::=--force-confold install -y perl wget curl ansible python3-apt python3-cryptography git ssl-cert cron locales locales-all poppler-utils catdoc libreoffice-nogui imagemagick debconf-utils lsb-release ca-certificates apt-transport-https gnupg2 unzip rsync nftables pwgen make build-essential certbot python3-certbot-dns-cloudflare sudo zip p7zip-full jq msmtp

if [[ "$SET_RUSSIAN_LOCALE" == 1 ]]; then
  install_progress "Настройка системной локали" "Configuring system locale"
  # locales-all обычно уже предоставляет ru_RU.UTF-8 после установки пакетов.
  ru_charmap="$(LC_ALL=ru_RU.UTF-8 locale charmap 2>&1)" || ru_charmap=""
  if [[ "$ru_charmap" != "UTF-8" ]]; then
    localedef -i ru_RU -f UTF-8 ru_RU.UTF-8
    ru_charmap="$(LC_ALL=ru_RU.UTF-8 locale charmap 2>&1)" || ru_charmap=""
  fi
  if [[ "$ru_charmap" != "UTF-8" ]]; then
    echo "Ошибка: локаль ru_RU.UTF-8 недоступна после генерации." >&2
    exit 1
  fi

  # update-locale использует разные системные файлы в Debian 12 и Debian 13.
  locale_file=/etc/default/locale
  if [[ "$VERSION_ID" == 13 ]]; then
    locale_file=/etc/locale.conf
  fi
  if [[ -f "$locale_file" ]]; then
    locale_backup="$(mktemp /root/.debianbitrixvm-locale.XXXXXX)"
    cp -- "$locale_file" "$locale_backup"
    cmp -s -- "$locale_file" "$locale_backup"
    echo "$(install_text "Резервная копия настроек локали" "Locale settings backup"): $locale_backup"
  fi
  update-locale --locale-file "$locale_file" LANG=ru_RU.UTF-8 LC_ALL
  export LANG=ru_RU.UTF-8 LC_ALL=ru_RU.UTF-8
  echo "$(install_text "Системная локаль установлена: ru_RU.UTF-8." "System locale set to ru_RU.UTF-8.")"
fi

# Доставляем на сервер скрипты установки, меню и вендорные файлы ДО запуска
# custom_bitrix_setup.sh: тогда установка берёт push-server, конфиги PHP,
# скрипты Bitrix и ключи репозиториев из локального каталога vm_menu/vendor,
# а не с чужих сайтов.
VENDOR_DIR_MENU="$DEST_DIR_MENU/$DIR_NAME_MENU/vendor"

install_progress "Проверка и размещение файлов проекта" "Verifying and deploying project files"
if [[ -n "$LOCAL_SOURCE" ]]; then
    echo "Локальный исходник: $LOCAL_SOURCE"
    SOURCE_DIR="$LOCAL_SOURCE"
else
    echo "Клонируем репозиторий проекта: $REPO_URL"
    clone_dir="$(mktemp -d)"
    SOURCE_DIR="$clone_dir/repo"
    git clone --branch "$BRANCH" --depth 1 --filter=blob:none --sparse "$REPO_URL" "$SOURCE_DIR"
    git -C "$SOURCE_DIR" sparse-checkout set "$DIR_NAME_MENU" vendor repositories tools
fi

for component in . "$DIR_NAME_MENU" vendor; do
    echo "Проверка целостности (SHA256): $component"
    ( cd "$SOURCE_DIR/$component" && sha256sum -c CHECKSUMS.sha256 --quiet ) \
        || { echo "Ошибка: проверка целостности не пройдена ($component)." >&2; exit 1; }
done

SETUP_SCRIPT="$SOURCE_DIR/repositories/bitrix-gt/custom_bitrix_setup.sh"
mkdir -p "$VENDOR_DIR_MENU"
rsync -a --delete --exclude=/vendor/ "$SOURCE_DIR/$DIR_NAME_MENU/" "$DEST_DIR_MENU/$DIR_NAME_MENU/"
rsync -a --delete "$SOURCE_DIR/vendor/" "$VENDOR_DIR_MENU/"
# Штатное обновление меню не перезаписывает этот файл.
source "$DEST_DIR_MENU/$DIR_NAME_MENU/bash_scripts/i18n.sh"
save_menu_language "$INSTALL_MENU_LANG"


# Запускаем скрипт установки окружения Bitrix (custom_bitrix_setup.sh).
# Он создаёт и выполняет /root/run.sh, а сгенерированные пароли сохраняет
# в /root/.bitrix_env.
install_progress "Установка СУБД, PHP и веб-служб" "Installing database, PHP and web services"
if [[ -f "$SETUP_SCRIPT" ]]; then
    BITRIXVM_TRACK_INSTALL=1 DB_ENGINE="$DB_ENGINE" BS_VENDOR_DIR="$VENDOR_DIR_MENU" bash "$SETUP_SCRIPT"
else
    echo "Ошибка: не найден custom_bitrix_setup.sh ($SETUP_SCRIPT)" >&2
    exit 1
fi


if [[ ! -f /root/.bitrix_env ]]; then
    echo "Ошибка: /root/.bitrix_env не создан — установка окружения Bitrix не завершилась." >&2
    echo "Смотрите /root/recipe.log." >&2
    exit 1
fi

# shellcheck disable=SC1091
. /root/.bitrix_env

if [[ ! -f /root/run.sh ]]; then
    echo "Ошибка: /root/run.sh не найден!" >&2
    exit 1
fi

# Дополнительно: проверяем наличие пароля root MySQL, созданного на этапе установки
# (custom_bitrix_setup.sh записывает его в /root/.my.cnf и задаёт через debconf).
if [[ ! -f /root/.my.cnf ]]; then
  echo "Ошибка: не найден /root/.my.cnf с паролем root MySQL." >&2
  exit 1
fi

if ! mysql --defaults-file=/root/.my.cnf -e "SELECT 1" >/dev/null 2>&1; then
  echo "Ошибка: не удаётся подключиться к MySQL с данными из /root/.my.cnf." >&2
  exit 1
fi

site_user_password=$(generate_password 24)

cd $DEST_DIR_MENU

chmod -R +x $DEST_DIR_MENU/$DIR_NAME_MENU

# Команда update_menu (лаунчер всегда берёт актуальный update_menu.sh с master)
# Лаунчер перезаписывается при каждом обновлении, чтобы не устаревать
cat > /usr/local/bin/update_menu <<'LAUNCHER'
#!/bin/bash
# Обновление меню Debian BitrixVM.
# Запускает актуальный update_menu.sh с GitHub: update_menu [--auto]
# raw.githubusercontent.com кэширует master до ~5 минут, поэтому основной
# источник — GitHub API (contents + Accept: raw); raw используется как резерв.
API_URL="https://api.github.com/repos/Bx-Project-Hub/DebianBitrixVM/contents/update_menu.sh?ref=master"
RAW_URL="https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/update_menu.sh?t=$(date +%s)"
tmp="$(mktemp)" || exit 1
trap 'rm -f "$tmp"' EXIT
if ! curl -fsSL -H "Accept: application/vnd.github.raw" "$API_URL" -o "$tmp" 2>/dev/null; then
  curl -fsSL "$RAW_URL" -o "$tmp" || { echo "Не удалось скачать update_menu.sh" >&2; exit 1; }
fi
[[ -s "$tmp" ]] || exit 1
bash "$tmp" "$@"
LAUNCHER
chmod 0755 /usr/local/bin/update_menu

# Включаем нужные модули Apache
a2enmod remoteip
a2enmod rewrite
a2dismod --force autoindex

cat > /etc/apache2/mods-enabled/remoteip.conf <<CONFIG_APACHE2_REMOTEIP
<IfModule remoteip_module>
 RemoteIPHeader X-Forwarded-For
 RemoteIPInternalProxy 127.0.0.1
</IfModule>
CONFIG_APACHE2_REMOTEIP

# Переключаем PHP по умолчанию на версию из конфигурации меню (по умолчанию 8.3)
source "$DEST_DIR_MENU/$DIR_NAME_MENU/bash_scripts/config.sh"

PHP_DEFAULT="${BS_PHP_VERSION_DEFAULT:-8.3}"
if [[ -x "/usr/bin/php${PHP_DEFAULT}" ]]; then
  update-alternatives --set php "/usr/bin/php${PHP_DEFAULT}"
  if [[ -x "/usr/bin/phar${PHP_DEFAULT}" ]]; then
    update-alternatives --set phar "/usr/bin/phar${PHP_DEFAULT}"
  fi
  if [[ -x "/usr/bin/phar.phar${PHP_DEFAULT}" ]]; then
    update-alternatives --set phar.phar "/usr/bin/phar.phar${PHP_DEFAULT}"
  fi
else
  echo "Внимание: PHP ${PHP_DEFAULT} не найден, альтернативы не изменены." >&2
fi

# Отключаем ненужные модули Apache
a2dismod --force negotiation filter

# Ссылка на меню:
ln -sfn "$FULL_PATH_MENU_FILE" "$DEST_DIR_MENU/menu.sh"
bash "$DEST_DIR_MENU/$DIR_NAME_MENU/bash_scripts/ssh_autostart.sh"

DOCUMENT_ROOT="${BS_PATH_SITES}/bx-site"

DELETE_FILES=(
  "$BS_PATH_APACHE_SITES_CONF/000-default.conf"
  "$BS_PATH_APACHE_SITES_ENABLED/000-default.conf"
)

install_progress "Настройка почтовой обёртки" "Configuring the mail wrapper"
ansible-playbook "$DEST_DIR_MENU/$DIR_NAME_MENU/ansible/playbooks/${BS_ANSIBLE_PB_SETTINGS_SMTP_SITES}" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS \
  -e "is_new_install_env=Y \
  account_name='' \
  smtp_file_sites_config=${BS_SMTP_FILE_SITES_CONFIG} \
  smtp_file_user_config=${BS_SMTP_FILE_USER_CONFIG} \
  smtp_file_group_user_config=${BS_SMTP_FILE_GROUP_USER_CONFIG} \
  smtp_file_permissions_config=${BS_SMTP_FILE_PERMISSIONS_CONFIG} \
  smtp_file_user_log=${BS_SMTP_FILE_USER_LOG} \
  smtp_file_group_user_log=${BS_SMTP_FILE_GROUP_USER_LOG} \
  smtp_path_wrapp_script_sh=${BS_SMTP_PATH_WRAPP_SCRIPT_SH}"

install_progress "Настройка основного сайта и служб Bitrix" "Configuring the primary site and Bitrix services"
ansible-playbook "$DEST_DIR_MENU/$DIR_NAME_MENU/ansible/playbooks/${BS_ANSIBLE_PB_INSTALL_NEW_FULL_ENVIRONMENT}" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS \
  -e "domain=default \
  db_name=${DB_NAME} \
  db_user=${DB_USER} \
  db_password=${DBPASS} \
  db_character_set_server=${BS_DB_CHARACTER_SET_SERVER} \
  db_collation_server=${BS_DB_COLLATION} \
  site_user_password=${site_user_password} \
  path_sites=${BS_PATH_SITES} \
  document_root=${DOCUMENT_ROOT} \
  delete_files=$(IFS=,; echo "${DELETE_FILES[*]}") \
  download_bitrix_install_files_new_site=$(IFS=,; echo "${BS_DOWNLOAD_BITRIX_INSTALL_FILES_NEW_SITE[*]}") \
  timeout_download_bitrix_install_files_new_site=${BS_TIMEOUT_DOWNLOAD_BITRIX_INSTALL_FILES_NEW_SITE} \
  user_server_sites=${BS_USER_SERVER_SITES} \
  group_user_server_sites=${BS_GROUP_USER_SERVER_SITES} \
  permissions_sites_dirs=${BS_PERMISSIONS_SITES_DIRS} \
  permissions_sites_files=${BS_PERMISSIONS_SITES_FILES} \
  service_nginx_name=${BS_SERVICE_NGINX_NAME} \
  path_nginx=${BS_PATH_NGINX} \
  path_nginx_sites_conf=${BS_PATH_NGINX_SITES_CONF} \
  path_nginx_sites_enabled=${BS_PATH_NGINX_SITES_ENABLED} \
  service_apache_name=${BS_SERVICE_APACHE_NAME} \
  path_apache=${BS_PATH_APACHE} \
  path_apache_sites_conf=${BS_PATH_APACHE_SITES_CONF} \
  path_apache_sites_enabled=${BS_PATH_APACHE_SITES_ENABLED} \
  smtp_path_wrapp_script_sh=${BS_SMTP_PATH_WRAPP_SCRIPT_SH} \
  bx_cron_agents_path_file_after_document_root=${BS_BX_CRON_AGENTS_PATH_FILE_AFTER_DOCUMENT_ROOT} \
  bx_cron_logs_path_dir=${BS_BX_CRON_LOGS_PATH_DIR} \
  bx_cron_logs_path_file=${BS_BX_CRON_LOGS_PATH_FILE} \
  push_server_config=${BS_PUSH_SERVER_CONFIG}"

install_result "$(install_text "Окружение установлено" "Environment installed")"
install_result "$(install_text "Проверка окружения" "Environment check")"
install_result "  ОС:     $(. /etc/os-release && echo "$PRETTY_NAME")"
install_result "  PHP:    $(php -r 'echo PHP_VERSION;' 2>/dev/null || echo 'не определена')"
install_result "  MySQL:  $(mysql --defaults-file=/root/.my.cnf -N -B -e 'SELECT VERSION();' 2>/dev/null || echo 'не определён')"
install_result "  Nginx:  $(nginx -v 2>&1 | sed 's#nginx/##; s#nginx version: ##' || echo 'не установлен')"
install_result "  Apache: $(apache2 -v 2>/dev/null | awk -F'[ /]' '/Server version/{print $4"/"$5}' || echo 'не установлен')"
install_result "  Node:   $(node -v 2>/dev/null || echo 'не установлен')"
for service in mysql nginx apache2 redis-server push-server; do
  service_state="$(systemctl is-active "$service" 2>/dev/null || true)"
  if [[ "$service_state" == active ]]; then
    install_result "  ${service}: $service_state"
  else
    printf 'INSTALL_CHECK_WARNING %s: %s\n' "$service" "${service_state:-unknown}"
  fi
done
# Пароль нужен администратору в терминале и не записывается в журналы.
printf '\nPassword for the user %s:\n%s\n' "$BS_USER_SERVER_SITES" "$site_user_password" >&3

END

BRANCH="$BRANCH" DB_ENGINE="$DB_ENGINE" LOCAL_SOURCE="$LOCAL_SOURCE" \
  SET_RUSSIAN_LOCALE="$SET_RUSSIAN_LOCALE" bash "$installer_script"

rm /root/run.sh
