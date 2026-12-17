#!/bin/bash
#
# Обновление меню Debian BitrixVM.
#
# Использование:
#   bash <(curl -sL https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/update_menu.sh)
#   bash <(wget -qO- https://raw.githubusercontent.com/Bx-Project-Hub/DebianBitrixVM/master/update_menu.sh)
#
# Схема (безопасная):
#   1. клон делается во ВРЕМЕННЫЙ каталог, поэтому обновление не зависит от того,
#      что уже лежит в /root (раньше clone падал, если /root/DebianBitrixVM существовал,
#      но скрипт всё равно печатал «Menu updated!»);
#   2. скачанные файлы меню и vendor проверяются по SHA256;
#   3. новое меню кладётся рядом как vm_menu.new, только потом backup и подмена;
#   4. при сбое подмены старое меню восстанавливается из backup; ошибки
#      настройки ярлыка и лаунчера после подмены возвращают ненулевой код.
#
set -o pipefail

# Режим без интерактивных сообщений — используется cron-задачей автообновления
AUTO_MODE=0
case "${1:-}" in
  --auto|-y) AUTO_MODE=1 ;;
esac

if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
  echo "Ошибка: обновление меню нужно запускать от root." >&2
  exit 1
fi

# Один запуск за раз, включая обновления из cron.
exec 9>/root/.debianbitrixvm-update.lock || exit 1
if ! flock -n 9; then
    echo "Обновление меню уже выполняется." >&2
    exit 1
fi

REPO_URL="https://github.com/Bx-Project-Hub/DebianBitrixVM.git"
BRANCH="master"

DIR_NAME_MENU="vm_menu"
DEST_DIR_MENU="/root"
FULL_PATH_MENU_FILE="$DEST_DIR_MENU/$DIR_NAME_MENU/menu.sh"
DEST_DIR_BACKUP_MENU="$DEST_DIR_MENU/backup_vm_menu"
NEW_DIR="$DEST_DIR_MENU/${DIR_NAME_MENU}.new"

fail() {
    echo "" >&2
    echo "Ошибка: $*" >&2
    echo "Текущее меню не изменено." >&2
    exit 1
}

apt-get update -y || fail "не удалось выполнить apt-get update"
if ! command -v git >/dev/null 2>&1; then
    apt-get install -y git || fail "не удалось установить git"
fi

# --- 1. Клон во временный каталог -------------------------------------------
TMP_DIR="$(mktemp -d)" || fail "не удалось создать временный каталог"
trap 'rm -rf "$TMP_DIR" "$NEW_DIR"' EXIT

git clone --depth 1 --filter=blob:none --sparse --branch "$BRANCH" "$REPO_URL" "$TMP_DIR/repo" \
    || fail "не удалось склонировать $REPO_URL"

cd "$TMP_DIR/repo" || fail "не удалось перейти в каталог клона"
git sparse-checkout set "$DIR_NAME_MENU" vendor || fail "не удалось получить каталоги $DIR_NAME_MENU и vendor"

# --- 2. Проверка скачанного меню --------------------------------------------
[ -f "$TMP_DIR/repo/$DIR_NAME_MENU/menu.sh" ] \
    || fail "в репозитории нет файла $DIR_NAME_MENU/menu.sh"
[ -f "$TMP_DIR/repo/$DIR_NAME_MENU/bash_scripts/config.sh" ] \
    || fail "в репозитории нет $DIR_NAME_MENU/bash_scripts/config.sh"
bash -n "$TMP_DIR/repo/$DIR_NAME_MENU/menu.sh" \
    || fail "скачанное меню не проходит проверку синтаксиса"
bash -n "$TMP_DIR/repo/$DIR_NAME_MENU/bash_scripts/config.sh" \
    || fail "скачанный config.sh не проходит проверку синтаксиса"

# Контроль целостности: сверяем SHA256 всех файлов меню с манифестом репозитория
if [ -f "$TMP_DIR/repo/$DIR_NAME_MENU/CHECKSUMS.sha256" ]; then
    ( cd "$TMP_DIR/repo/$DIR_NAME_MENU" && sha256sum -c CHECKSUMS.sha256 --quiet ) \
        || fail "контрольные суммы меню не совпадают — обновление отменено"
else
    fail "в репозитории нет $DIR_NAME_MENU/CHECKSUMS.sha256"
fi

new_version="$(sed -n 's/^BS_VERSION_MENU="\(.*\)"$/\1/p' "$TMP_DIR/repo/$DIR_NAME_MENU/bash_scripts/config.sh" | head -n1)"

# Refuse to replace an installed newer version, including a locally deployed build.
[[ "$new_version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "не удалось определить версию скачанного меню"
installed_config="$DEST_DIR_MENU/$DIR_NAME_MENU/bash_scripts/config.sh"
if [[ -f "$installed_config" ]]; then
    current_version="$(sed -n 's/^BS_VERSION_MENU="\([0-9.]*\)"$/\1/p' "$installed_config" | head -n1)"
    if [[ "$current_version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] &&
       [[ "$current_version" != "$new_version" ]] &&
       [[ "$(printf '%s\n%s\n' "$new_version" "$current_version" | LC_ALL=C sort -V | tail -n1)" == "$current_version" ]]; then
        fail "установлена более новая версия $current_version; загрузка $new_version отменена"
    fi
fi

# --- 3. Раскладываем новое меню рядом ---------------------------------------
rm -rf "$NEW_DIR"
cp -a "$TMP_DIR/repo/$DIR_NAME_MENU" "$NEW_DIR" || fail "не удалось скопировать новое меню"
chmod +x "$NEW_DIR/menu.sh" || fail "не удалось выставить права на новое меню"

# Vendor входит в новую копию только после проверки и успешного копирования.
VENDOR_SOURCE="$TMP_DIR/repo/vendor"
[ -f "$VENDOR_SOURCE/CHECKSUMS.sha256" ] \
    || fail "в репозитории нет манифеста vendor"
( cd "$VENDOR_SOURCE" && sha256sum -c CHECKSUMS.sha256 --quiet ) \
    || fail "контрольные суммы vendor не совпадают"
cp -a "$VENDOR_SOURCE" "$NEW_DIR/vendor" || fail "не удалось скопировать vendor"

# --- 4. Backup текущего меню ------------------------------------------------
full_path_backup_menu=""

if [ -d "$DEST_DIR_MENU/$DIR_NAME_MENU" ]; then
    mkdir -p "$DEST_DIR_BACKUP_MENU" || fail "не удалось создать каталог backup"
    full_path_backup_menu="$(mktemp -d "$DEST_DIR_BACKUP_MENU/$(date +%Y%m%d-%H%M%S).XXXXXX")" \
        || fail "не удалось создать каталог резервной копии"
    mv -f "$DEST_DIR_MENU/$DIR_NAME_MENU" "$full_path_backup_menu/$DIR_NAME_MENU" \
        || fail "не удалось переместить текущее меню в backup"
else
    full_path_backup_menu=""
fi

# --- 5. Подмена с откатом ---------------------------------------------------
if ! mv -f "$NEW_DIR" "$DEST_DIR_MENU/$DIR_NAME_MENU"; then
    if [ -n "$full_path_backup_menu" ]; then
        if ! mv -f "$full_path_backup_menu/$DIR_NAME_MENU" "$DEST_DIR_MENU/$DIR_NAME_MENU"; then
            echo "Ошибка отката. Резервная копия: $full_path_backup_menu/$DIR_NAME_MENU" >&2
            exit 1
        fi
        echo "Выполнен откат из backup: $full_path_backup_menu/$DIR_NAME_MENU" >&2
    fi
    fail "не удалось заменить меню"
fi

# --- 6. Символическая ссылка и автозапуск в интерактивном SSH-сеансе --------
if ! ln -sfn "$FULL_PATH_MENU_FILE" "$DEST_DIR_MENU/menu.sh"; then
    echo "Меню обновлено, но не удалось создать ссылку $DEST_DIR_MENU/menu.sh." >&2
    exit 1
fi

if ! bash "$DEST_DIR_MENU/$DIR_NAME_MENU/bash_scripts/ssh_autostart.sh"; then
    echo "Меню обновлено, но не удалось настроить автозапуск по SSH." >&2
    exit 1
fi

# Успех подтверждаем по версии меню, которое откроет /root/menu.sh.
installed_entry="$DEST_DIR_MENU/menu.sh"
installed_version="$(sed -n 's/^BS_VERSION_MENU="\(.*\)"$/\1/p' "$DEST_DIR_MENU/$DIR_NAME_MENU/bash_scripts/config.sh")"
if [[ ! -L "$installed_entry" || ! "$installed_entry" -ef "$FULL_PATH_MENU_FILE" ||
      ! -x "$installed_entry" || -z "$new_version" || "$installed_version" != "$new_version" ]]; then
    echo "Ошибка: не удалось подтвердить установленную версию через $DEST_DIR_MENU/menu.sh." >&2
    exit 1
fi

# Лаунчер для команды update_menu и для cron-задачи автообновления:
# всегда скачивает актуальный скрипт с master, поэтому не устаревает.
# Лаунчер перезаписывается при каждом обновлении, чтобы не устаревать
if ! cat > /usr/local/bin/update_menu <<'LAUNCHER'
#!/bin/bash
# Обновление меню Debian BitrixVM.
# Запускает актуальный update_menu.sh с GitHub: bash update_menu [--auto]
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
then
    echo "Меню обновлено, но не удалось записать /usr/local/bin/update_menu." >&2
    exit 1
fi
chmod 0755 /usr/local/bin/update_menu || exit 1


# Сбрасываем кеш проверки версии, иначе меню ещё сутки показывает старую версию
rm -f /root/.cache/debianbitrixvm/{new-version,config}

echo ""
echo "Меню обновлено до версии ${new_version:-?}"
if [ -n "$full_path_backup_menu" ]; then
    echo "Резервная копия предыдущего меню: $full_path_backup_menu/$DIR_NAME_MENU"
fi
if [ "${AUTO_MODE:-0}" != "1" ]; then
    echo "Запуск: /root/menu.sh"
fi
echo ""
