#!/bin/bash
dir="$(dirname "$(readlink -f "$0")")"
# Если оболочка осталась в каталоге, перемещённом при обновлении,
# относительный запуск должен открыть установленную версию.
case "$dir" in
  /root/backup_vm_menu/*/vm_menu)
    if [[ -x /root/vm_menu/menu.sh && ! "$dir/menu.sh" -ef /root/vm_menu/menu.sh ]]; then
      exec /root/vm_menu/menu.sh "$@"
    fi
    ;;
esac
dir_helpers="$dir/helpers"

# Исходная локаль нужна для выбора языка интерфейса: подмена на C.UTF-8 ниже
# иначе сделала бы любой сервер «английским» или «русским» без учёта настроек.
export BS_LOCALE_ORIGINAL="${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}"

# Ansible нужен UTF-8. Проверяем локаль, включая настройки клиента SSH.
menu_charmap="$(locale charmap 2>&1)" || menu_charmap=""
if [[ "$menu_charmap" != "UTF-8" ]]; then
  export LC_ALL=C.UTF-8
fi

# clear(1) без TERM ругается — подставляем безопасное значение
# (актуально при запуске из минимального окружения, cron, CI).
if [[ -z "${TERM:-}" ]]; then
  export TERM="xterm"
fi

source "$dir/bash_scripts/config.sh"
source "$dir/bash_scripts/functions.sh"

require_root

if ! check_supported_os; then
  echo "$(t boot.unsupported)" >&2
  echo "$(t boot.current_os "${OS_NAME:-unknown}" "${OS_VERSION:-unknown}")" >&2
  echo "$(t boot.continue)" >&2
  sleep 5
fi

first_run_setup
main_menu;














