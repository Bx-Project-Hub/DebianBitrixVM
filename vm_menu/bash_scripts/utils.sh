#!/bin/bash

declare -A ARR_ALL_DIR_SITES_DATA

# Генерация пароля.
# Символы подобраны так, чтобы пароль безопасно проходил через shell,
# SQL, .settings.php и .my.cnf: без кавычек, обратных слэшей, $, #, !, &, ;, |, пробелов.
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

# Определение ОС (Debian 12/13) для шапки меню и проверок совместимости.
function get_os_info() {
  OS_NAME=""
  OS_VERSION=""
  OS_CODENAME=""

  if [ -f /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    OS_NAME="${NAME:-Debian}"
    OS_VERSION="${VERSION_ID:-}"
    OS_CODENAME="${VERSION_CODENAME:-}"
  fi

  OS_DESCRIPTION="${OS_NAME} ${OS_VERSION} (${OS_CODENAME:-unknown})"
}

# Проверка, что запущено на поддерживаемой версии Debian.
function check_supported_os() {
  get_os_info
  local v
  for v in "${BS_SUPPORTED_OS_VERSIONS[@]}"; do
    if [[ "${OS_VERSION}" == "$v" ]]; then
      return 0
    fi
  done
  return 1
}

# Массив каталогов сайтов (публичный, для меню).
# В отличие от find -type d -o -type l, учитывает приоритет операторов и не ломается на пробелах.
function get_sites_array() {
  SITES_LIST=()

  [ -d "$BS_PATH_SITES" ] || return 0

  local entry name
  while IFS= read -r entry; do
    name="$(basename "$entry")"
    [[ "$name" == "." || "$name" == ".." ]] && continue
    [[ "$name" == .* ]] && continue

    local excluded=0
    local ex
    for ex in "${BS_EXCLUDED_DIRS_SITES[@]}"; do
      [[ "$name" == "$ex" ]] && excluded=1 && break
    done
    [[ $excluded -eq 1 ]] && continue

    SITES_LIST+=("$name")
  done < <(find "$BS_PATH_SITES" -mindepth 1 -maxdepth 1 \( -type d -o -type l \) | sort)
}

# Тип сайта: full (ядро) или link (символические ссылки на общее ядро).
function get_site_type() {
  local site="$1"
  local path_site="$BS_PATH_SITES/$site"

  if [ -L "$path_site/local" ] || [ -L "$path_site/bitrix" ]; then
    printf 'link'
  else
    printf 'full'
  fi
}

# Чтение имени БД и пользователя из .settings.php сайта.
function get_site_db_data() {
  local path_site="$1"
  SITE_DB_NAME=""
  SITE_DB_USER=""

  if [ -f "$path_site/.settings.php" ] && command -v php >/dev/null 2>&1; then
    # shellcheck disable=SC2016
    SITE_DB_NAME="$(php -r '$s = include $argv[1]; echo $s["connections"]["value"]["default"]["database"] ?? "";' "$path_site/.settings.php" 2>/dev/null)"
    # shellcheck disable=SC2016
    SITE_DB_USER="$(php -r '$s = include $argv[1]; echo $s["connections"]["value"]["default"]["login"] ?? "";' "$path_site/.settings.php" 2>/dev/null)"
  fi
}

list_sites(){
  ARR_ALL_DIR_SITES_DATA=()
  ARR_ALL_DIR_SITES=()
  echo -e "   $(t sites.in_path "${BS_PATH_SITES}")\n"

  fill_array() {
    local index=0
    local tmp_dir
    get_sites_array
    for tmp_dir in "${SITES_LIST[@]}"; do
      ARR_ALL_DIR_SITES+=("$tmp_dir")
      ARR_ALL_DIR_SITES_DATA["${index}_dir"]="$tmp_dir"
      ARR_ALL_DIR_SITES_DATA[$index,is_default]="$(t common.no)"
      ARR_ALL_DIR_SITES_DATA[$index,is_https]="$(t common.no)"
      ARR_ALL_DIR_SITES_DATA[$index,type]="$(get_site_type "$tmp_dir")"
      ARR_ALL_DIR_SITES_DATA[$index,doc_root]="$BS_PATH_SITES/$tmp_dir"

      if [[ "$tmp_dir" == "$BS_DEFAULT_SITE_NAME" ]]; then
        ARR_ALL_DIR_SITES_DATA[$index,is_default]="$(t common.yes)"
      fi

      if [[ -f "$BS_PATH_SITES/$tmp_dir/.htsecure" ]]; then
        ARR_ALL_DIR_SITES_DATA[$index,is_https]="$(t common.yes)"
      fi

      ((index++))
    done

    TOTAL_SITES="$index"
  }

  print_line() {
    printf "   +"
    for _ in {1..26}; do printf "-"; done
    printf "+"
    for _ in {1..12}; do printf "-"; done
    printf "+"
    for _ in {1..10}; do printf "-"; done
    printf "+"
    for _ in {1..12}; do printf "-"; done
    printf "+"
    for _ in {1..44}; do printf "-"; done
    printf "+\n"
  }

  print_table() {
    print_line
    printf "   | %s | %s | %s | %s | %s |\n" \
      "$(pad_right "$(t sites.col_dir)" 26)" \
      "$(pad_right "$(t sites.col_type)" 12)" \
      "$(pad_right "$(t sites.col_default)" 10)" \
      "$(pad_right "$(t sites.col_https)" 12)" \
      "$(pad_right "$(t sites.col_docroot)" 44)"
    print_line

    local index=0
    while [[ -n "${ARR_ALL_DIR_SITES_DATA["${index}_dir"]:-}" ]]; do
      printf "   | %s | %s | %s | %s | %s |\n" \
        "$(pad_right "${ARR_ALL_DIR_SITES_DATA["${index}_dir"]}" 26)" \
        "$(pad_right "${ARR_ALL_DIR_SITES_DATA[$index,type]:-}" 12)" \
        "$(pad_right "${ARR_ALL_DIR_SITES_DATA[$index,is_default]:-}" 10)" \
        "$(pad_right "${ARR_ALL_DIR_SITES_DATA[$index,is_https]:-}" 12)" \
        "$(pad_right "${ARR_ALL_DIR_SITES_DATA[$index,doc_root]:-}" 44)"
      print_line
      ((index++))
    done

    if [[ ${TOTAL_SITES:-0} -eq 0 ]]; then
      echo "   $(t sites.none)"
    else
      echo -e "\n   $(t sites.type_note)"
    fi
  }

  fill_array
  print_table
  get_current_version_php
}

press_any_key_to_return_menu(){
    echo -e "\n";
    read -r -p "   $(t common.press_enter)" _
}

# Запрос подтверждения действия (y/n, по умолчанию — нет).
function confirm_action() {
    local message="${1:-$(t common.confirm_default)}"
    local answer
    read -r -p "   ${message} (y/N): " answer
    [[ "$answer" =~ ^[YyNn]?$ ]] || return 1
    [[ "$answer" =~ ^[Yy]$ ]]
}

# Проверка, что меню запущено от root.
function require_root() {
    if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
        echo "$(t common.need_root)" >&2
        echo "$(t common.need_root_hint)" >&2
        exit 1
    fi
}

read_by_def(){
    local message=${1}   
    local var_name=${2}  
    local def_val=${3}   
    local user_input     

    read -r -p "$message" user_input

    if [[ -z "$user_input" ]]; then
        printf -v "$var_name" "%s" "$def_val"
    else
        printf -v "$var_name" "%s" "$user_input"
    fi
}

function load_bitrix_vm_version() {
  unset $BS_VAR_NAME_BVM
  if test -f "$BS_VAR_PATH_FILE_BVM"; then
      source "${BS_VAR_PATH_FILE_BVM}"
  fi
}

function get_interfaces() {
  ip -o -4 addr list | grep -v ' lo ' | awk '{print $2, $4}'
}

function get_ip_current_server() {
  while true; do
    interfaces=$(get_interfaces)
    if [ -n "$interfaces" ]; then
        break
    fi
  done

  CURRENT_SERVER_IP="$(t status.interfaces)"

  while read -r line; do
      iface=$(echo "$line" | awk '{print $1}')
      ip=$(echo "$line" | awk '{print $2}' | cut -d'/' -f1)
      CURRENT_SERVER_IP+="          $iface → $ip\n"
  done <<< "$interfaces"
}

############################################################
# Цвета и панель состояния сервера (шапка меню)
############################################################

# ANSI-цвета. Отключаются, если вывод не в терминал, задан NO_COLOR
# или в конфигурации BS_USE_COLOR=false.
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ] && [ "${BS_USE_COLOR:-true}" = true ]; then
    C_RESET=$'\e[0m'
    C_BOLD=$'\e[1m'
    C_DIM=$'\e[2m'
    C_RED=$'\e[31m'
    C_GREEN=$'\e[32m'
    C_YELLOW=$'\e[33m'
    C_BLUE=$'\e[34m'
    C_MAGENTA=$'\e[35m'
    C_CYAN=$'\e[36m'
    C_GREY=$'\e[90m'
else
    C_RESET=""; C_BOLD=""; C_DIM=""; C_RED=""; C_GREEN=""
    C_YELLOW=""; C_BLUE=""; C_MAGENTA=""; C_CYAN=""; C_GREY=""
fi

# Цвет по порогу: <70 — зелёный, 70–89 — жёлтый, >=90 — красный.
function severity_color() {
    local value="${1:-0}"
    [[ "$value" =~ ^[0-9]+$ ]] || { printf '%s' "$C_GREEN"; return; }
    if (( value >= 90 )); then
        printf '%s' "$C_RED"
    elif (( value >= 70 )); then
        printf '%s' "$C_YELLOW"
    else
        printf '%s' "$C_GREEN"
    fi
}

function get_cpu_count() {
    local n
    n="$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null)"
    printf '%s' "${n:-1}"
}

# Три значения load average: "0.14 0.09 0.05"
function get_load_average() {
    [ -r /proc/loadavg ] || { printf '%s %s %s' "$(t common.na)" "$(t common.na)" "$(t common.na)"; return; }
    awk '{print $1, $2, $3}' /proc/loadavg
}

# Загрузка CPU в процентах за окно BS_CPU_SAMPLE_MS (по разнице счётчиков /proc/stat).
# Пустая строка, если замер невозможен.
function get_cpu_usage_percent() {
    [ -r /proc/stat ] || return 0
    local sample_ms="${BS_CPU_SAMPLE_MS:-200}"
    local first second
    first="$(awk '/^cpu /{busy=$2+$3+$4+$7+$8+$9; idle=$5+$6; print busy, busy+idle}' /proc/stat)"
    if (( sample_ms > 0 )); then
        sleep "$(awk -v ms="$sample_ms" 'BEGIN{printf "%.3f", ms/1000}')"
    fi
    second="$(awk '/^cpu /{busy=$2+$3+$4+$7+$8+$9; idle=$5+$6; print busy, busy+idle}' /proc/stat)"

    awk -v a="$first" -v b="$second" 'BEGIN{
        split(a, x, " "); split(b, y, " ");
        dt = y[2] - x[2]; di = y[1] - x[1];
        if (dt <= 0) exit;
        printf "%d", (di * 100) / dt
    }'
}

# Память: "1.2 / 5.8 ГБ (21%)"
function get_memory_usage() {
    [ -r /proc/meminfo ] || { printf '%s' "$(t common.na)"; return; }
    local gb
    gb="$(t common.gb)"
    awk -v na="$(t common.na)" -v gb="$gb" '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{
        if (t == 0) { printf "%s", na; exit }
        used = t - a;
        printf "%.1f / %.1f %s (%d%%)", used/1048576, t/1048576, gb, (used*100)/t
    }' /proc/meminfo
}

# Процент занятости корневого раздела
function get_disk_usage_percent_root() {
    df -P / 2>/dev/null | awk 'NR==2{gsub("%","",$5); print $5}'
}

# Диск: "8.4G / 28G (30%)"
function get_disk_usage_root() {
    df -Ph / 2>/dev/null | awk 'NR==2{printf "%s / %s (%s)", $3, $2, $5}'
}

# Устройства под корневой ФС, включая физические диски под LVM и RAID.
function get_root_disks() {
    local source disks name type size transport subsystems
    source="$(findmnt --noheadings --nofsroot --output SOURCE --target / 2>/dev/null)" || return 1
    [[ "$source" == /dev/* ]] || return 1
    disks="$(lsblk --inverse --raw --noheadings --output KNAME,TYPE,SIZE,SUBSYSTEMS,TRAN -- "$source" 2>/dev/null)" || return 1

    local -A seen=()
    while read -r name type size subsystems transport; do
        [[ "$type" == disk && -z "${seen[$name]:-}" ]] || continue
        seen[$name]=1
        case ":$subsystems:" in
            *:scsi:virtio:*) transport=virtio-scsi ;;
            *:virtio:*) transport=virtio ;;
        esac
        case "$transport" in
            virtio-scsi) transport='VirtIO SCSI' ;;
            virtio) transport=VirtIO ;;
            nvme) transport=NVMe ;;
            '') case "$name" in
                    nvme[0-9]*n[0-9]*) transport=NVMe ;;
                    vd[a-z]*) transport=VirtIO ;;
                    *) transport="$(t status.transport_unknown)" ;;
                esac ;;
            *) transport="${transport^^}" ;;
        esac
        printf '%s · %s · %s\n' "$name" "$size" "$transport"
    done <<< "$disks"
}

# dd выводит объём и длительность. Пересчитываем в десятичные МБ/с.
function get_disk_benchmark_rate() {
    local stats
    stats="$(LC_ALL=C timeout --kill-after=3s 30s dd bs=1M count=128 "$@" 2>&1)" || return 1
    LC_ALL=C awk -F ', ' '
        /^[0-9]+ bytes / && $1 + 0 == 134217728 && $(NF-1) + 0 > 0 {
            printf "%.1f", 134.217728 / ($(NF-1) + 0)
            found=1
        }
        END {if (!found) exit 1}
    ' <<< "$stats"
}

# Подобие по скорости чтения, когда sysfs не раскрывает физический интерфейс.
function get_disk_performance_profile() {
    local whole_mbps="${1%%.*}"
    if (( whole_mbps > 1200 )); then
        t diskbench.profile_fast
    elif (( whole_mbps > 600 )); then
        t diskbench.profile_middle
    else
        t diskbench.profile_slow
    fi
}

# Аптайм: "3 ч 28 мин"
function get_uptime_short() {
    local s d h m
    s="$(awk '{print int($1)}' /proc/uptime 2>/dev/null)"
    [ -z "$s" ] && { printf '%s' "$(t common.na)"; return; }
    d=$(( s / 86400 )); h=$(( (s % 86400) / 3600 )); m=$(( (s % 3600) / 60 ))
    if (( d > 0 )); then
        t common.dhms "$d" "$h" "$m"
    elif (( h > 0 )); then
        t common.hm "$h" "$m"
    else
        t common.m "$m"
    fi
}

# Получить вендорный файл: приоритет у локальной копии в BS_VENDOR_DIR,
# иначе — из репозитория проекта (BS_VENDOR_RAW_BASE), а не с чужого сайта.
function vendor_get() {  # vendor_get <путь внутри vendor> <куда; "-" = stdout>
    local rel="$1" dest="$2"
    local src="${BS_VENDOR_DIR:-/root/vm_menu/vendor}/${rel}"
    if [ -f "$src" ]; then
        # Контроль целостности: сверяем SHA256 с vendor/CHECKSUMS.sha256
        local manifest="${BS_VENDOR_DIR:-/root/vm_menu/vendor}/CHECKSUMS.sha256"
        if [ -f "$manifest" ]; then
            local expected actual
            expected="$(awk -v f="$rel" '$2 == f { print $1 }' "$manifest")"
            actual="$(sha256sum "$src" | awk '{print $1}')"
            if [ -z "$expected" ] || [ "$expected" != "$actual" ]; then
                printf '%s\n' "$(t common.vendor_checksum "$rel")" >&2
                return 1
            fi
        fi
        if [ "$dest" = "-" ]; then cat "$src"; else cp -f "$src" "$dest"; fi
        return $?
    fi
    local url="${BS_VENDOR_RAW_BASE:-}/$rel"
    if [ "$dest" = "-" ]; then
        curl -fsSL "$url"
    else
        curl -fsSL -o "$dest" "$url"
    fi
}

# Дополнить строку справа пробелами до ширины в СИМВОЛАХ.
# Нужно потому, что bash printf '%-Ns' считает БАЙТЫ: для кириллицы (2 байта
# на букву) ширина «съедается» и колонки разъезжаются. ${#text} считает символы.
function pad_right() {
    local text="$1" width="${2:-0}"
    local pad=$(( width - ${#text} ))
    (( pad < 0 )) && pad=0
    printf '%s%*s' "$text" "$pad" ""
}

# Повторить символ N раз (устойчиво к N=0 и к многобайтным символам вроде «─»)
function repeat_char() {
    local n="${1:-0}" ch="${2:-─}" buf=""
    (( n <= 0 )) && return 0
    printf -v buf '%*s' "$n" ""
    printf '%s' "${buf// /$ch}"
}

# Строка панели: $1 — «чистый» текст (для расчёта ширины), $2 — цветной вариант
function status_panel_row() {
    local plain="$1" colored="${2:-$1}"
    local width="${BS_STATUS_PANEL_WIDTH:-52}"
    local inner=$(( width - 2 ))
    if (( ${#plain} > inner )); then
        plain="${plain:0:inner-1}…"
        colored="$plain"
    fi
    local pad=$(( inner - ${#plain} ))
    (( pad < 0 )) && pad=0
    printf '   %s│%s %s%*s %s│%s\n' "$C_DIM" "$C_RESET" "$colored" "$pad" "" "$C_DIM" "$C_RESET"
}

# Строка карточки в общей сетке. Короткие карточки дополняются пустыми строками
# перед нижней рамкой, чтобы границы соседних карточек совпадали.
function dashboard_panel_line() {
    local -n lines="$1"
    local row="$2" height="$3"
    local line
    if (( row == height - 1 )); then
        line="${lines[${#lines[@]}-1]}"
    elif (( row < ${#lines[@]} - 1 )); then
        line="${lines[row]}"
    else
        line="$(status_panel_row "")"
    fi
    printf '%s' "${line:3}"
}

function firewall_records() {
    python3 "$dir/../helpers/firewall/manage.py" list 2>/dev/null
}

# Wrap port badges at the full dashboard width, keeping every recommended port visible.
function render_firewall_panel() {
    local records="$1" id group port state recommendation last_group="" plain="" colored=""
    local cell cell_color color symbol inner=$(( BS_STATUS_PANEL_WIDTH - 2 ))
    panel_top "$(t fw.title)"
    status_panel_row "$(t fw.legend)"
    while IFS=$'\t' read -r id group port state recommendation; do
        [[ -n "$port" ]] || continue
        if [[ "$group" != "$last_group" ]]; then
            [[ -z "$plain" ]] || status_panel_row "$plain" "$colored"
            status_panel_row "$(t "fw.group.$group")" "${C_BOLD}$(t "fw.group.$group")${C_RESET}"
            plain=""
            colored=""
            last_group="$group"
        fi
        case "$state" in
            open) color="$C_GREEN"; symbol="+" ;;
            closed) color="$C_RED"; symbol="-" ;;
            *) color="$C_YELLOW"; symbol="?" ;;
        esac
        cell="${port} ${symbol}"
        cell_color="${port} ${color}${symbol}${C_RESET}"
        if [[ -n "$plain" ]] && (( ${#plain} + 3 + ${#cell} > inner )); then
            status_panel_row "$plain" "$colored"
            plain=""
            colored=""
        fi
        if [[ -n "$plain" ]]; then plain+="   "; colored+="   "; fi
        plain+="$cell"
        colored+="$cell_color"
    done <<< "$records"
    [[ -z "$plain" ]] || status_panel_row "$plain" "$colored"
    if [[ -z "$records" ]]; then status_panel_row "$(t fw.unavailable)"; fi
    panel_bottom
}

function render_dashboard() {
    local -a panels=() slots=(left middle right)
    local -a left=() middle=() right=()
    if [[ "${BS_STATUS_PANEL:-true}" == true && -n "${STATUS_PANEL_READY:-}" ]]; then
        panels+=(render_status_panel)
    fi
    if [[ "${BS_STATUS_PANEL_SITES:-true}" == true && -n "${ENV_PANEL_READY:-}" ]]; then
        panels+=(render_environment_panel)
    fi
    panels+=(render_core_services)

    local terminal_width="${COLUMNS:-80}" tty_size
    if [[ -t 1 ]] && tty_size="$(stty size 2>/dev/null)"; then
        terminal_width="${tty_size##* }"
    fi
    [[ "$terminal_width" =~ ^[1-9][0-9]{0,3}$ ]] || terminal_width=80

    local preferred="${BS_STATUS_PANEL_WIDTH:-52}"
    [[ "$preferred" =~ ^[1-9][0-9]{1,2}$ ]] && (( preferred >= 32 )) || preferred=52
    local columns=${#panels[@]}
    while (( columns > 1 && columns * (preferred + 5) > terminal_width )); do
        columns=$(( columns - 1 ))
    done

    local BS_STATUS_PANEL_WIDTH=$(( terminal_width / columns - 5 ))
    (( BS_STATUS_PANEL_WIDTH <= preferred + 12 )) || BS_STATUS_PANEL_WIDTH=$(( preferred + 12 ))
    (( BS_STATUS_PANEL_WIDTH >= 12 )) || BS_STATUS_PANEL_WIDTH=12

    local offset count i row height
    for (( offset=0; offset<${#panels[@]}; offset+=columns )); do
        count=$(( ${#panels[@]} - offset ))
        (( count <= columns )) || count="$columns"
        for (( i=0; i<count; i++ )); do
            mapfile -t "${slots[i]}" < <("${panels[offset+i]}")
        done
        height=${#left[@]}
        if (( count >= 2 && ${#middle[@]} > height )); then height=${#middle[@]}; fi
        if (( count == 3 && ${#right[@]} > height )); then height=${#right[@]}; fi
        for (( row=0; row<height; row++ )); do
            for (( i=0; i<count; i++ )); do
                printf '   '
                dashboard_panel_line "${slots[i]}" "$row" "$height"
            done
            printf '\n'
        done
        printf '\n'
    done
    # The additional panel spans the same horizontal area as the dashboard grid.
    BS_STATUS_PANEL_WIDTH=$(( columns * (BS_STATUS_PANEL_WIDTH + 5) - 5 ))
    render_firewall_panel "${FIREWALL_RECORDS:-$(firewall_records)}"
    printf '\n'
}

# Панель состояния сервера. Данные собираются в do_load_menu (collect_status_panel).
function render_status_panel() {
    [ "${BS_STATUS_PANEL:-true}" = true ] || return 0
    [ -n "${STATUS_PANEL_READY:-}" ] || return 0

    panel_top "$(t status.title)"

    # Подписи выравниваются по ширине 11 символов: plain-строка нужна для расчёта
    # ширины панели, colored — тот же текст с ANSI-цветами.
    local system_state system_message system_color
    system_state="${STATUS_SYSTEM_STATE:-unknown}"
    system_message="$(t "status.system_$system_state")"
    system_color="$C_YELLOW"
    case "$system_state" in
        running) system_color="$C_GREEN" ;;
        degraded|maintenance) system_color="$C_RED" ;;
    esac
    local l_system
    l_system="$(pad_right "$(t status.system)" 11)"
    status_panel_row "${l_system}${system_message}" \
        "${C_GREY}${l_system}${C_RESET}${system_color}${system_message}${C_RESET}"

    if [[ "$system_state" == degraded ]]; then
        local failed_count="${#STATUS_FAILED_UNITS[@]}" unit
        status_panel_row "$(t diag.failed_count "$failed_count") · $(t diag.more)"
        for unit in "${STATUS_FAILED_UNITS[@]:0:2}"; do
            status_panel_row "  $unit" "  ${C_RED}${unit}${C_RESET}"
        done
    fi

    local l_load l_cpu l_mem l_disk l_uptime
    l_load="$(pad_right "$(t status.load)" 11)"
    l_cpu="$(pad_right "CPU" 11)"
    l_mem="$(pad_right "$(t status.mem)" 11)"
    l_disk="$(pad_right "$(t status.disk)" 11)"
    l_uptime="$(pad_right "$(t status.uptime)" 11)"

    local load_plain="${l_load}${STATUS_LOAD}   ${STATUS_CPU_COUNT} CPU"
    status_panel_row "$load_plain" \
        "${C_GREY}${l_load}${C_RESET}${C_BOLD}${STATUS_LOAD}${C_RESET}   ${C_GREY}${STATUS_CPU_COUNT} CPU${C_RESET}"

    local cpu_plain="${l_cpu}${STATUS_CPU_PCT}%"
    status_panel_row "$cpu_plain" \
        "${C_GREY}${l_cpu}${C_RESET}$(severity_color "$STATUS_CPU_PCT")${C_BOLD}${STATUS_CPU_PCT}%${C_RESET}"

    local mem_plain="${l_mem}${STATUS_MEM}"
    status_panel_row "$mem_plain" \
        "${C_GREY}${l_mem}${C_RESET}$(severity_color "${STATUS_MEM_PCT:-0}")${STATUS_MEM}${C_RESET}"

    local disk_plain="${l_disk}${STATUS_DISK}"
    status_panel_row "$disk_plain" \
        "${C_GREY}${l_disk}${C_RESET}$(severity_color "${STATUS_DISK_PCT:-0}")${STATUS_DISK}${C_RESET}"

    local disk disk_label
    disk_label="$(pad_right "$(t status.device)" 11)"
    for disk in "${STATUS_ROOT_DISKS[@]}"; do
        status_panel_row "${disk_label}${disk}" "${C_GREY}${disk_label}${C_RESET}${disk}"
        disk_label="$(pad_right "" 11)"
    done

    local uptime_plain="${l_uptime}${STATUS_UPTIME}"
    status_panel_row "$uptime_plain" \
        "${C_GREY}${l_uptime}${C_RESET}${STATUS_UPTIME}"

    panel_bottom
}

# Собираем данные панели (вызывается из do_load_menu раз за отрисовку).
function collect_status_panel() {
    [ "${BS_STATUS_PANEL:-true}" = true ] || return 0

    STATUS_SYSTEM_STATE="$(systemctl is-system-running 2>/dev/null)" || true
    case "$STATUS_SYSTEM_STATE" in
        running|degraded|maintenance|starting|initializing|stopping|offline) ;;
        *) STATUS_SYSTEM_STATE=unknown ;;
    esac

    STATUS_FAILED_UNITS=()
    if [[ "$STATUS_SYSTEM_STATE" == degraded ]]; then
        mapfile -t STATUS_FAILED_UNITS < <(list_failed_units)
    fi

    local root_disks
    root_disks="$(get_root_disks)" || root_disks=""
    mapfile -t STATUS_ROOT_DISKS <<< "${root_disks:-$(t status.device_unknown)}"

    STATUS_LOAD="$(get_load_average)"
    STATUS_CPU_COUNT="$(get_cpu_count)"
    STATUS_CPU_PCT="$(get_cpu_usage_percent)"
    [ -n "$STATUS_CPU_PCT" ] || STATUS_CPU_PCT="$(t common.na)"

    STATUS_MEM="$(get_memory_usage)"
    STATUS_MEM_PCT="$(printf '%s' "$STATUS_MEM" | sed -n 's/.*(\([0-9]\+\)%).*/\1/p')"

    STATUS_DISK="$(get_disk_usage_root)"
    [ -n "$STATUS_DISK" ] || STATUS_DISK="$(t common.na)"
    STATUS_DISK_PCT="$(get_disk_usage_percent_root)"

    STATUS_UPTIME="$(get_uptime_short)"

    STATUS_PANEL_READY=1
}

############################################################
# Панель «Установлено»: сайты, сертификаты, push&pull, дополнения
############################################################

# Срок действия сертификата Let's Encrypt для домена — в днях. Пусто, если нет.
function get_site_ssl_days() {
    local domain="$1"
    local pem="/etc/letsencrypt/live/${domain}/cert.pem"

    if [[ "$domain" == "$BS_DEFAULT_SITE_NAME" ]]; then
        local pool_domain
        if pool_domain="$(get_primary_portal_domain)" && [[ -n "$pool_domain" ]]; then
            pem="/etc/letsencrypt/live/bitrixvm-pool-${pool_domain}/cert.pem"
        fi
    fi

    [ -r "$pem" ] || return 0

    local end_date end_epoch now_epoch
    end_date="$(openssl x509 -in "$pem" -noout -enddate 2>/dev/null | cut -d= -f2)"
    [ -n "$end_date" ] || return 0

    end_epoch="$(date -d "$end_date" +%s 2>/dev/null)" || return 0
    now_epoch="$(date +%s)"

    printf '%s' "$(( (end_epoch - now_epoch) / 86400 ))"
}

# Цвет по остатку дней сертификата
function ssl_days_color() {
    local days="${1:-}"
    [[ "$days" =~ ^-?[0-9]+$ ]] || { printf '%s' "$C_GREY"; return; }
    if (( days < 14 )); then
        printf '%s' "$C_RED"
    elif (( days < 30 )); then
        printf '%s' "$C_YELLOW"
    else
        printf '%s' "$C_GREEN"
    fi
}

# Сравнение версий вида 2.9.1 / v2.9.1 / 2.10.0-rc1
# Возвращает 0, только если $1 СТРОГО новее $2.
version_is_newer() {
    local candidate="${1#v}" current="${2#v}"
    [[ -z "$candidate" || -z "$current" ]] && return 1
    [[ "$candidate" == "$current" ]] && return 1
    # sort -V -C: 0, если текущая версия не больше предлагаемой (список уже отсортирован)
    printf '%s\n%s\n' "$current" "$candidate" | sort -V -C
}


function get_push_server_version() {
    local f="/opt/push-server/package.json"
    [ -r "$f" ] || return 0
    awk -F'"' '/"version"/{print $4; exit}' "$f" 2>/dev/null
}

function package_is_installed() {
    [[ "$(dpkg-query -W -f='${db:Status-Status}' "$1" 2>/dev/null)" == installed ]]
}

function addon_service_status() {
    local state load
    load="$(systemctl show -p LoadState --value "$1.service" 2>/dev/null)" || true
    if [[ -z "$load" || "$load" == not-found ]]; then
        if [[ -n "${2:-}" ]] && package_is_installed "$2"; then
            t ext.status_partial
        else
            t ext.status_absent
        fi
        return
    fi
    state="$(get_service_state "$1")"
    t ext.status_service "$state"
}

# The worker depends on a restored/installed portal and successful API setup.
function transformer_portal_files_ready() {
    local root="$1"
    [[ -n "$root" && -f "$root/bitrix/modules/main/include/prolog_before.php" &&
       -d "$root/bitrix/modules/transformer" &&
       -f "$root/bitrix/modules/transformercontroller/tools/sys_workerd.php" ]]
}

function transformer_display_state() {
    local state root enabled
    state="$(get_service_state transformer)"
    if [[ "$state" == inactive ]]; then
        root="$(systemctl show -p WorkingDirectory --value transformer.service 2>/dev/null)" || root=""
        enabled="$(systemctl show -p UnitFileState --value transformer.service 2>/dev/null)" || enabled=""
        if [[ -f /var/lib/bitrixvm-transformer.pending ]] ||
            { [[ "$enabled" == disabled && -n "$root" ]] && ! transformer_portal_files_ready "$root"; }; then
            if transformer_portal_files_ready "$root"; then
                t conv.await_config
            else
                t conv.await_portal
            fi
            return
        fi
    fi
    printf '%s' "$state"
}

function addon_conversion_status() {
    local worker broker
    worker="$(systemctl show -p LoadState --value transformer.service 2>/dev/null)" || true
    broker="$(systemctl show -p LoadState --value rabbitmq-server.service 2>/dev/null)" || true
    if [[ -z "$worker" || "$worker" == not-found ]]; then
        if [[ -n "$broker" && "$broker" != not-found ]]; then t ext.status_partial; else t ext.status_absent; fi
    elif [[ -z "$broker" || "$broker" == not-found || ! -x /usr/bin/libreoffice ]]; then
        t ext.status_partial
    else
        t ext.status_conversion "$(transformer_display_state)" "$(get_service_state rabbitmq-server)"
    fi
}

function package_has_apt_candidate() {
    LC_ALL=C apt-cache policy "$1" 2>/dev/null |
        awk '$1 == "Candidate:" && $2 != "(none)" {found=1} END {exit !found}'
}

function addon_package_group_status() {
    local item package installed=0 total=0 found
    local -a candidates
    for item in "$@"; do
        IFS='|' read -r -a candidates <<< "$item"
        found=0
        for package in "${candidates[@]}"; do
            if package_is_installed "$package"; then
                found=1
                break
            fi
        done
        installed=$(( installed + found ))
        if (( found )); then
            total=$(( total + 1 ))
        else
            for package in "${candidates[@]}"; do
                if package_has_apt_candidate "$package"; then
                    total=$(( total + 1 ))
                    break
                fi
            done
        fi
    done
    if (( installed == 0 )); then
        t ext.status_absent
    elif (( installed == total )); then
        t ext.status_installed
    else
        t ext.status_packages "$installed" "$total"
    fi
}

function addon_restore_status() {
    local site count=0
    local -a SITES_LIST=()
    get_sites_array
    for site in "${SITES_LIST[@]}"; do
        if [[ -f "$BS_PATH_SITES/$site/restore.php" ]]; then
            count=$(( count + 1 ))
        fi
    done
    if (( count )); then t ext.status_restore "$count"; else t ext.status_absent; fi
}

function addon_memcached_status() {
    if package_is_installed memcached && ! php -m 2>/dev/null | grep -ixq memcached; then
        t ext.status_partial
    else
        addon_service_status memcached memcached
    fi
}

# Дополнения BitrixVM с установленными unit-файлами systemd.
function get_installed_addon_units() {
    local units
    units="$(systemctl list-unit-files --type=service --no-legend --no-pager \
        sphinxsearch.service netdata.service rabbitmq-server.service transformer.service \
        postgresql.service memcached.service 'php*-fpm.service' 2>/dev/null)" || return 1
    awk '$1 ~ /[.]service$/ { sub(/[.]service$/, "", $1); print $1 }' <<< "$units"
}

# Автообновление меню по crontab: включено / выключено
function menu_autoupdate_enabled() {
    crontab -l 2>/dev/null | grep -q "${BS_MENU_AUTOUPDATE_MARKER}"
}

# Расписание из crontab (первые 5 полей) — для строки меню
function menu_autoupdate_schedule() {
    crontab -l 2>/dev/null \
        | grep "${BS_MENU_AUTOUPDATE_MARKER}" \
        | head -1 \
        | awk '{print $1" "$2" "$3" "$4" "$5}'
}

# Подсказка-ссылка на панель Netdata. Пустая строка, если Netdata не установлен
# или не запущен — тогда строка в меню не выводится.
function netdata_stats_hint() {
    systemctl is-active --quiet netdata 2>/dev/null || return 0
    # The direct address is useful only when the firewall explicitly allows the port.
    awk -F '\t' '$3 == "19999/tcp" && $4 == "open" { found=1 } END { exit !found }' \
        <<< "${FIREWALL_RECORDS:-$(firewall_records)}" || return 0

    # CURRENT_SERVER_IP может содержать многострочный блок «Сетевые интерфейсы и IP»
    local host
    host="$(printf '%s\n' "${CURRENT_SERVER_IP:-}" | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | head -1)"
    if [ -z "$host" ]; then
        host="$(hostname -I 2>/dev/null | awk '{print $1}')"
    fi
    [ -n "$host" ] || return 0

    printf '%s' "$(t env.netdata_stats "http://${host}:19999")"
}

# Собираем данные панели «Установлено»
function collect_environment_panel() {
    [ "${BS_STATUS_PANEL_SITES:-true}" = true ] || return 0

    local max_sites="${BS_STATUS_MAX_SITES:-5}"

    get_sites_array
    ENV_SITES_TOTAL="${#SITES_LIST[@]}"
    ENV_SITES_LINES=()

    local site type ssl_days shown=0 is_default
    for site in "${SITES_LIST[@]}"; do
        (( shown >= max_sites )) && break
        type="$(get_site_type "$site")"
        ssl_days="$(get_site_ssl_days "$site")"
        is_default=0
        [ "$site" = "${BS_DEFAULT_SITE_NAME:-}" ] && is_default=1
        ENV_SITES_LINES+=("${site}|${type}|${ssl_days}|${is_default}")
        shown=$(( shown + 1 ))
    done
    ENV_SITES_REST=$(( ENV_SITES_TOTAL - shown ))

    local push_version push_state
    push_version="$(get_push_server_version)"
    push_state="$(get_service_state "$BS_PUSH_SERVER_SERVICE_NAME")"
    ENV_PUSH="${push_version:-?}|${push_state}"

    ENV_ADDON_UNITS="$(get_installed_addon_units)" || ENV_ADDON_UNITS=""

    ENV_PANEL_READY=1
}

# Универсальный верх панели
function panel_top() {
    local title="$1"
    local width="${BS_STATUS_PANEL_WIDTH:-52}"
    local fill=$(( width - ${#title} ))
    (( fill < 2 )) && fill=2
    local left=$(( fill / 2 ))
    local right=$(( fill - left ))

    printf '   %s┌%s%s%s%s%s%s┐%s\n' \
        "$C_DIM" "$(repeat_char "$left")" "$C_RESET" \
        "${C_BOLD}${C_CYAN}${title}${C_RESET}" \
        "$C_DIM" "$(repeat_char "$right")" "$C_RESET"
}

# Универсальный низ панели
function panel_bottom() {
    local width="${BS_STATUS_PANEL_WIDTH:-52}"
    printf '   %s└%s┘%s\n' "$C_DIM" "$(repeat_char "$width")" "$C_RESET"
}

# Панель «Установлено»: домены, сертификаты, push&pull, дополнения
function render_environment_panel() {
    [ "${BS_STATUS_PANEL_SITES:-true}" = true ] || return 0
    [ -n "${ENV_PANEL_READY:-}" ] || return 0

    panel_top "$(t env.title)"

    status_panel_row "$(t env.sites "${ENV_SITES_TOTAL}")" "$(t env.sites "${C_BOLD}${ENV_SITES_TOTAL}${C_RESET}")"

    local line site type ssl_days is_default type_plain type_colored domain_padded
    for line in "${ENV_SITES_LINES[@]}"; do
        IFS='|' read -r site type ssl_days is_default <<< "$line"
        domain_padded="$(printf '%-22.22s' "$site")"

        type_plain="${type}"
        type_colored="${C_GREY}${type}${C_RESET}"
        if [ "${is_default:-0}" = "1" ]; then
            type_plain="${type} · $(t env.default)"
            type_colored="${C_GREY}${type} · ${C_CYAN}$(t env.default)${C_RESET}"
        fi

        if [[ "$ssl_days" =~ ^-?[0-9]+$ ]]; then
            ssl_plain="$(t env.ssl_days "$ssl_days")"
            ssl_colored="$(ssl_days_color "$ssl_days")$(t env.ssl_days "$ssl_days")${C_RESET}"
        else
            ssl_plain="$(t env.no_ssl)"
            ssl_colored="${C_GREY}$(t env.no_ssl)${C_RESET}"
        fi

        if (( ${BS_STATUS_PANEL_WIDTH:-52} < 50 )); then
            status_panel_row "  ${site}" "  ${C_BOLD}${site}${C_RESET}"
            status_panel_row "    ${type_plain}   ${ssl_plain}" \
                "    ${type_colored}   ${ssl_colored}"
        else
            status_panel_row "  ${domain_padded} ${type_plain}   ${ssl_plain}" \
                "  ${C_BOLD}${domain_padded}${C_RESET} ${type_colored}   ${ssl_colored}"
        fi
    done

    if (( ${ENV_SITES_REST:-0} > 0 )); then
        status_panel_row "  $(t env.and_more "${ENV_SITES_REST}")" "  ${C_GREY}$(t env.and_more "${ENV_SITES_REST}")${C_RESET}"
    fi

    if (( ENV_SITES_TOTAL == 0 )); then
        status_panel_row "  $(t env.no_sites)" "  ${C_GREY}$(t env.no_sites)${C_RESET}"
    fi

    local pool_domain
    if pool_domain="$(get_primary_portal_domain)" && [[ -n "$pool_domain" ]]; then
        status_panel_row "$(t pool.current "$pool_domain")"
    fi

    local push_version push_state push_color
    IFS='|' read -r push_version push_state <<< "${ENV_PUSH:-?|not-found}"
    case "$push_state" in
        active)          push_color="$C_GREEN" ;;
        inactive|failed) push_color="$C_RED" ;;
        *)               push_color="$C_YELLOW" ;;
    esac
    status_panel_row "Push&Pull  ${push_version}  ${push_state}" \
        "${C_GREY}Push&Pull${C_RESET}  ${push_version}  ${push_color}${push_state}${C_RESET}"

    if [[ -n "${ENV_ADDON_UNITS:-}" ]]; then
        status_panel_row "$(t env.addon_services)"
        local unit state
        while read -r unit; do
            if [[ "$unit" == transformer ]]; then
                state="$(transformer_display_state)"
            else
                state="$(get_service_state "$unit")"
            fi
            status_panel_row "  ${unit}=${state}" "  $(service_badge "$unit" "$state")"
        done <<< "$ENV_ADDON_UNITS"
    else
        status_panel_row "$(t env.addons_none)" \
            "${C_GREY}$(t env.addons_none)${C_RESET}"
    fi

    panel_bottom
}

function get_current_version_php() {
    local version=""

    if command -v php >/dev/null 2>&1; then
        version="$(php -r 'echo PHP_MAJOR_VERSION, ".", PHP_MINOR_VERSION;' 2>/dev/null)"
    fi

    echo -e "\n   $(t php.current "${version:-$(t common.undefined)}")"
}

function get_available_version_php() {
    echo -e "\n   $(t php.available)\n"

    local versions
    versions="$(apt-cache search --names-only '^php8\.[0-9]+$' 2>/dev/null | awk '{print $1}' | sort -V -u)"

    if [[ -z "$versions" ]]; then
        echo "   $(t php.cant_list)"
        echo "   $(t php.check_repo)"
    else
        local version
        for version in $versions; do
            printf '   - %s\n' "${version#php}"
        done
    fi

    echo -e "\n"
}

# Состояние systemd-сервиса: active / inactive / not-found
function get_service_state() {
    local service="$1"
    local state

    state="$(systemctl is-active "$service" 2>/dev/null)" || true
    if [[ -z "$state" || "$state" == "unknown" ]]; then
        state="not-found"
    fi

    printf '%s' "$state"
}

# Цветной бейдж сервиса для шапки меню: "nginx=active" (зелёный) / "mysql=failed" (красный)
function service_badge() {
    local name="$1"
    local state="${2:-}" color

    [[ -n "$state" ]] || state="$(get_service_state "$name")"
    case "$state" in
        active)            color="$C_GREEN" ;;
        inactive|failed)   color="$C_RED" ;;
        *)                 color="$C_YELLOW" ;;
    esac

    printf '%s%s%s=%s%s%s' "$C_GREY" "$name" "$C_RESET" "$color" "$state" "$C_RESET"
}

# У разных пакетов СУБД отличаются имена unit-файлов.
function get_database_service_name() {
    local unit load_state
    for unit in "$BS_MYSQL_SERVICE_NAME" mysql mysqld mariadb; do
        load_state="$(systemctl show --property=LoadState --value "$unit.service" 2>/dev/null)" || continue
        case "$load_state" in
            loaded|masked|error|bad-setting) printf '%s' "$unit"; return 0 ;;
        esac
    done
    printf '%s' "$BS_MYSQL_SERVICE_NAME"
}

function get_primary_portal_domain() {
    local file=/etc/nginx/bitrixvm-pool-domain
    [[ -r "$file" ]] && head -n 1 "$file"
}

function list_failed_units() {
    systemctl list-units --state=failed --plain --no-legend --no-pager 2>/dev/null |
        awk 'NF {print $1}'
}

function get_core_service_names() {
    printf '%s\n' "$BS_SERVICE_NGINX_NAME" "$BS_SERVICE_APACHE_NAME" "$(get_database_service_name)" \
        "$BS_REDIS_SERVICE_NAME" "$BS_PUSH_SERVER_SERVICE_NAME" cron nftables ssh certbot.timer
}

# CPU — среднее за 0,5 с в процентах одного ядра, RAM — по cgroup.
function print_service_resources() {
    local -a units=()
    mapfile -t units < <(get_core_service_names)
    local extra
    while IFS= read -r extra; do
        [[ -z "$extra" ]] || units+=("$extra")
    done < <(get_installed_addon_units)
    local before after started finished unavailable
    unavailable="$(t common.na)"
    started="$(awk '{print $1}' /proc/uptime)"
    before="$(systemctl show --property=Id,CPUUsageNSec "${units[@]}" 2>/dev/null)" || true
    sleep 0.5
    after="$(systemctl show --property=Id,CPUUsageNSec,MemoryCurrent,ActiveEnterTimestampMonotonic,ActiveState "${units[@]}" 2>/dev/null)" || true
    finished="$(awk '{print $1}' /proc/uptime)"
    LC_ALL=C awk -v elapsed="$started" -v now="$finished" -v na="$unavailable" '
        BEGIN { RS=""; FS="\n"; delta=now-elapsed }
        {
            delete p
            for (i=1; i<=NF; i++) {
                split($i, kv, "=")
                p[kv[1]]=kv[2]
            }
            id=p["Id"]; cpu=p["CPUUsageNSec"]; ram=p["MemoryCurrent"]; since=p["ActiveEnterTimestampMonotonic"]
            if (id=="") next
            if (p["ActiveState"]=="") { if (cpu ~ /^[0-9]+$/ && cpu<1e19) previous[id]=cpu; next }
            percentage=memory=age=na
            if (id in previous && cpu ~ /^[0-9]+$/ && cpu<1e19 && cpu>=previous[id] && delta>0)
                percentage=sprintf("%.1f%%", (cpu-previous[id])/(delta*1e7))
            if (ram ~ /^[0-9]+$/ && ram<1e19) memory=sprintf("%.1f MiB", ram/1048576)
            if (p["ActiveState"]=="active" && since>0 && since/1e6<=now) {
                seconds=int(now-since/1e6)
                age=sprintf("%02d:%02d:%02d", int(seconds/3600), int(seconds%3600/60), seconds%60)
            }
            printf "   %-23s %-9s %-11s %-10s %s\n", id, percentage, memory, age, p["ActiveState"]
        }
    ' <<< "$before"$'\n\n'"$after"
}

function render_core_services() {
    panel_top "$(t status.services_title)"
    local service state plain colored pending="" pending_color=""
    local cell_width=$(( (${BS_STATUS_PANEL_WIDTH:-52} - 2) / 2 ))
    while IFS= read -r service; do
        state="$(get_service_state "$service")"
        plain="$service=$state"
        colored="$(service_badge "$service" "$state")"
        if [[ -n "$pending" ]]; then
            if (( ${#pending} < cell_width && ${#plain} <= cell_width )); then
                local gap=$(( cell_width - ${#pending} ))
                status_panel_row "$(pad_right "$pending" "$cell_width")$plain" \
                    "$pending_color$(printf '%*s' "$gap" '')$colored"
                pending=""
                continue
            fi
            status_panel_row "$pending" "$pending_color"
        fi
        pending="$plain"
        pending_color="$colored"
    done < <(get_core_service_names)
    if [[ -n "$pending" ]]; then
        status_panel_row "$pending" "$pending_color"
    fi
    panel_bottom
}

# Версия MySQL-сервера (с указанием Percona, если используется Percona Server)
function get_mysql_version() {
    command -v "$BS_MYSQL_CMD" >/dev/null 2>&1 || return 0

    local out version
    out="$("$BS_MYSQL_CMD" --version 2>/dev/null)"
    version="$(printf '%s' "$out" | sed -E 's/.*Distrib ([0-9.]+).*/\1/; s/^mysql  Ver ([0-9.]+).*/\1/' | head -n1)"

    if printf '%s' "$out" | grep -qi percona; then
        printf '%s (Percona)' "$version"
    else
        printf '%s' "$version"
    fi
}

# Состояние PHP-модуля Apache (загружен ли mod_php соответствующей версии)
# В Debian файлы называются php8.3.load / php8.3.conf,
# в других сборках встречается php8.3_module.load — поддерживаем оба варианта.
function get_active_php_module() {
    local module
    for module in "${BS_PATH_APACHE}/mods-enabled"/php[0-9]*.load; do
        [[ -e "$module" ]] || continue
        basename "$module" | sed -E 's/^php([0-9.]+)(_module)?\.load$/\1/'
        return 0
    done
    return 1
}
