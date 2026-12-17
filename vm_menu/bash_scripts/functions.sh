#!/bin/bash
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

source "$dir/i18n.sh"
# Если меню запущено через menu.sh, язык уже выбран там; при прямом запуске — выбираем здесь.
[[ -n "${BS_MENU_LANG_CURRENT:-}" ]] || i18n_init
source "$dir/utils.sh"
source "$dir/actions.sh"

function do_load_menu() {
  action_check_new_version_menu &
  load_bitrix_vm_version
  get_os_info
  CURRENT_PHP_VERSION="$(php -r 'echo PHP_MAJOR_VERSION, ".", PHP_MINOR_VERSION;' 2>/dev/null)"
  CURRENT_MYSQL_VERSION="$(get_mysql_version)"
  if [ "$BS_SHOW_IP_CURRENT_SERVER_IN_MENU" = true ]; then
    get_ip_current_server
  fi
  collect_status_panel
  collect_environment_panel
  FIREWALL_RECORDS="$(firewall_records)"
  SERVER_HOSTNAME="$(hostname -f 2>/dev/null || cat /etc/hostname 2>/dev/null)"
}

main_menu(){
    command=""
    until [[ "$command" == "0" ]]; do
    # A separate update may replace files while this Bash process retains old functions.
    local installed_version
    installed_version="$(sed -n 's/^BS_VERSION_MENU="\([0-9.]*\)"$/\1/p' "${BS_PATH_MENU_FILE%/*}/bash_scripts/config.sh" 2>/dev/null | head -n1)"
    if [[ -n "$installed_version" && -x "$BS_PATH_MENU_FILE" ]] && version_is_newer "$installed_version" "$BS_VERSION_MENU"; then
        exec "$BS_PATH_MENU_FILE"
    fi
    clear

    do_load_menu

    local msg_menu_emulate_bitrix_vm
    if [[ -n "${!BS_VAR_NAME_BVM}" ]]; then
      msg_menu_emulate_bitrix_vm="$(t menu.item_emulate_off "${!BS_VAR_NAME_BVM}")"
    else
      msg_menu_emulate_bitrix_vm="$(t menu.item_emulate_on "${BS_VAR_NAME_BVM}")"
    fi

    local msg_new_version_menu=""
    local update_menu_action=""
    local nv=""
    if [ -f "/root/.cache/debianbitrixvm/new-version" ]; then
      read -r nv < /root/.cache/debianbitrixvm/new-version || nv=""
      # Показываем уведомление, только если предложенная версия СТРОГО новее
      # текущей. Защита от залипшего файла после откатов и даунгрейдов.
      if [[ -n "$nv" ]] && version_is_newer "$nv" "$BS_VERSION_MENU"; then
        msg_new_version_menu="$(t menu.new_version "$BS_VERSION_MENU" "$nv" "$BS_REPOSITORY_URL" "$BS_REPOSITORY_URL")"
        update_menu_action="$(t menu.update_action)"
      else
        rm -f /root/.cache/debianbitrixvm/new-version
        nv=""
      fi
    fi

    echo ""
    echo -e "   ${C_BOLD}${C_CYAN}Debian BitrixVM ${BS_VERSION_MENU}${C_RESET} ${C_GREY}$(t menu.tagline)${C_RESET}"
    echo -e "   ${C_GREY}$(t menu.label_os)${C_RESET} ${OS_DESCRIPTION}   ${C_DIM}|${C_RESET}   ${C_GREY}PHP:${C_RESET} ${C_BOLD}${C_GREEN}${CURRENT_PHP_VERSION:-$(t common.undefined)}${C_RESET}   ${C_DIM}|${C_RESET}   ${C_GREY}MySQL:${C_RESET} ${C_BOLD}${C_GREEN}${CURRENT_MYSQL_VERSION:-$(t common.undefined)}${C_RESET}"
    if [ "$BS_SHOW_IP_CURRENT_SERVER_IN_MENU" = true ]; then
      echo -e "   ${C_GREY}${CURRENT_SERVER_IP}${C_RESET}"
    fi
    echo ""
    render_dashboard
    local netdata_hint
    netdata_hint="$(netdata_stats_hint)"
    if [ -n "$netdata_hint" ]; then
      echo -e "   ${C_GREY}${netdata_hint}${C_RESET}"
    fi
    if [[ -n "$msg_new_version_menu" ]]; then
      echo -e "${msg_new_version_menu}"
    fi

    echo -e "   ${C_BOLD}${C_BLUE}$(t menu.section_sites)${C_RESET}"
    echo -e "     ${C_YELLOW}1)${C_RESET} $(t menu.item_sites) ${C_GREY}$(t menu.item_sites_hint)${C_RESET}"
    echo -e "     ${C_YELLOW}2)${C_RESET} $(t menu.item_add) ${C_GREY}$(t menu.item_add_hint)${C_RESET}"
    echo -e "     ${C_YELLOW}3)${C_RESET} $(t menu.item_delete) ${C_GREY}$(t menu.item_delete_hint)${C_RESET}"
    echo ""
    echo -e "   ${C_BOLD}${C_BLUE}$(t menu.section_access)${C_RESET}"
    echo -e "     ${C_YELLOW}4)${C_RESET} $(t menu.item_ssl)"
    echo -e "     ${C_YELLOW}5)${C_RESET} $(t menu.item_redirect)"
    echo ""
    echo -e "   ${C_BOLD}${C_BLUE}$(t menu.section_env)${C_RESET}"
    echo -e "     ${C_YELLOW}6)${C_RESET} $(t menu.item_php) ${C_GREY}$(t menu.item_php_hint "${CURRENT_PHP_VERSION:-$(t common.undefined)}")${C_RESET}"
    echo -e "     ${C_YELLOW}7)${C_RESET} $(t menu.item_smtp)"
    echo -e "     ${C_YELLOW}8)${C_RESET} $(t menu.item_addons) ${C_GREY}$(t menu.item_addons_hint)${C_RESET}"
    echo -e "     ${C_YELLOW}9)${C_RESET} ${msg_menu_emulate_bitrix_vm}"
    echo -e "     ${C_YELLOW}10)${C_RESET} $(t menu.item_push)"
    echo ""
    echo -e "   ${C_BOLD}${C_BLUE}$(t menu.section_server)${C_RESET}"
    echo -e "     ${C_YELLOW}A)${C_RESET} $(t menu.item_update_pkgs) ${C_GREY}$(t menu.item_update_pkgs_hint)${C_RESET}"
    echo -e "     ${C_YELLOW}R)${C_RESET} $(t menu.item_reboot)"
    echo -e "     ${C_YELLOW}P)${C_RESET} $(t menu.item_poweroff)"
    if [[ -n "$nv" ]]; then
      echo -e "     ${C_YELLOW}U)${C_RESET} $(t menu.item_menu_new)"
    else
      echo -e "     ${C_YELLOW}U)${C_RESET} $(t menu.item_menu_current) ${C_GREY}$(t menu.item_menu_current_hint)${C_RESET}"
    fi
    if menu_autoupdate_enabled; then
      echo -e "     ${C_YELLOW}C)${C_RESET} $(t menu.item_autoupd_off "$(menu_autoupdate_schedule)")"
    else
      echo -e "     ${C_YELLOW}C)${C_RESET} $(t menu.item_autoupd_on)"
    fi
    echo -e "     ${C_YELLOW}N)${C_RESET} $(t menu.item_hostname "${SERVER_HOSTNAME:-?}")"
    echo -e "     ${C_YELLOW}D)${C_RESET} $(t menu.item_disk_benchmark)"
    echo -e "     ${C_YELLOW}S)${C_RESET} $(t menu.item_diagnostics)"
    echo -e "     ${C_YELLOW}B)${C_RESET} $(t menu.item_pool)"
    echo -e "     ${C_YELLOW}F)${C_RESET} $(t fw.menu)"
    echo -e "     ${C_YELLOW}L)${C_RESET} $(t menu.item_language)"

    echo ""
    echo -e "     ${C_YELLOW}H)${C_RESET} $(t menu.item_help)"
    echo -e "     ${C_YELLOW}0)${C_RESET} $(t menu.item_exit)"
    echo -e "\n"
    if [ -n "${update_menu_action}" ]; then
      echo -e "\e[33m   ${update_menu_action}\e[0m"
    fi
    echo -n "   $(t common.enter_command) "
    read -r command

    case "$command" in
     "1") show_sites_dirs ;;
     "2") add_site ;;
     "3") delete_site ;;
     "4") get_lets_encrypt_certificate ;;
     "5") enable_or_disable_redirect_http_to_https ;;
     "6") change_php_version ;;
     "7") settings_smtp_sites ;;
     "8") menu_install_extensions ;;
     "9") action_emulate_bitrix_vm ;;
     "10") push_menu ;;
     "A"|"a") update_server ;;
     "R"|"r") reboot_server ;;
     "P"|"p") power_off_server ;;
     "U"|"u"|"update_menu") update_menu ;;
     "C"|"c"|"autoupdate") action_toggle_menu_autoupdate ;;
     "N"|"n"|"hostname") server_hostname ;;
     "D"|"d") disk_benchmark; press_any_key_to_return_menu ;;
     "S"|"s") show_service_diagnostics ;;
     "B"|"b") bind_primary_portal; press_any_key_to_return_menu ;;
     "F"|"f") manage_firewall ;;
     "L"|"l") change_menu_language ;;
     "H"|"h"|"?") show_help ;;
     "DELETE_SITE") delete_site ;;
     0|z|q) exit ;;
     *) echo -e "\n   $(t common.unknown_command "${command}")"; sleep 2 ;;
    esac
    done
}

menu_install_extensions(){
    local command=""
    until [[ "$command" == "0" ]]; do
    clear

    echo -e "\n   $(t ext.title)\n"
    printf '     1) %s  [%s]\n' "$(t ext.sphinx "$BS_SPHINX_PACKAGE")" "$(addon_service_status "$BS_SPHINX_SERVICE_NAME" "$BS_SPHINX_PACKAGE")"
    printf '     2) %s  [%s]\n' "$(t ext.converter)" "$(addon_conversion_status)"
    printf '     3) %s  [%s]\n' "$(t ext.netdata)" "$(addon_service_status netdata netdata)"
    printf '     4) %s  [%s]\n' "$(t ext.postgres)" "$(addon_service_status postgresql postgresql)"
    printf '     5) %s  [%s]\n' "$(t ext.restore)" "$(addon_restore_status)"
    printf '     6) %s  [%s]\n' "$(t ext.apps_cms)" "$(addon_package_group_status "${BS_APPS_BITRIX_CMS[@]}")"
    printf '     7) %s  [%s]\n' "$(t ext.apps_b24)" "$(addon_package_group_status "${BS_APPS_BITRIX24[@]}")"
    printf '     8) %s  [%s]\n' "$(t ext.memcached)" "$(addon_memcached_status)"
    echo "     0) $(t common.back_main)"
    echo ""
    echo -n "   $(t common.enter_command) "
    read -r command

    case "$command" in
     "1") install_sphinx ;;
     "2") install_file_conversion_server ;;
     "3") install_netdata ;;
     "4") install_postgres ;;
     "5") manage_restore_script ;;
     "6") apps_menu cms ;;
     "7") apps_menu b24 ;;
     "8") install_memcached ;;
     0|z|q) return ;;
     *) echo "   $(t common.unknown_command_short)"; sleep 2 ;;
    esac
    done
}

############################################################
# Интерактивные действия меню
############################################################

function manage_firewall() {
    local records id group port state recommendation last_group command desired result="" color
    local -A states=() labels=()
    while true; do
        clear
        printf '\n   %s\n' "$(t fw.title)"
        printf '   %s\n   %s\n\n' "$(t fw.scope)" "$(t fw.instructions)"
        [[ -z "$result" ]] || printf '   %s\n\n' "$result"
        result=""
        records="$(firewall_records)"
        states=(); labels=(); last_group=""
        while IFS=$'\t' read -r id group port state recommendation; do
            [[ -n "$port" ]] || continue
            if [[ "$group" != "$last_group" ]]; then
                printf '\n   %s%s%s\n' "$C_BOLD" "$(t "fw.group.$group")" "$C_RESET"
                last_group="$group"
            fi
            case "$state" in
                open) color="$C_GREEN" ;;
                closed) color="$C_RED" ;;
                *) color="$C_YELLOW" ;;
            esac
            printf '   %3s  %-10s %s%s%s  %s\n' "$id" "$port" "$color" \
                "$(pad_right "$(t "fw.state.$state")" 12)" "$C_RESET" "$(t "fw.rec.$recommendation")"
            [[ "$id" == '-' ]] || { states["$id"]="$state"; labels["$id"]="$port"; }
        done <<< "$records"
        printf '\n     0) %s\n' "$(t common.back_main)"
        read -r -p "   $(t common.enter_command) " command || return
        [[ "$command" == 0 ]] && return
        if [[ ! "$command" =~ ^[0-9]{1,2}$ ]]; then
            result="$(t common.unknown_command_short)"
            continue
        fi
        if [[ -z "${states[$command]:-}" ]]; then
            result="$(t common.unknown_command_short)"
            continue
        fi
        state="${states[$command]}"
        port="${labels[$command]}"
        case "$state" in
            open) desired=closed ;;
            closed) desired=open ;;
            *) result="$(t fw.unavailable)"; continue ;;
        esac
        if [[ "$port" == 80/tcp || "$port" == 443/tcp ]]; then
            printf '\n   %s\n' "$(t "fw.critical.${port%/*}")"
            if ! confirm_action "$(t fw.confirm "$port" "$(t "fw.state.$desired")")"; then
                result="$(t common.cancelled)"
                continue
            fi
        fi
        if result="$(python3 "$dir/../helpers/firewall/manage.py" set "$command" "$desired" "$state" 2>&1)"; then
            result="$(t fw.changed "$port" "$(t "fw.state.$desired")") · $(t fw.backup "$result")"
        else
            result="$(t fw.failed) $result"
        fi
    done
}

function show_sites_dirs() {
    clear
    list_sites
    press_any_key_to_return_menu
}

# Проверка доменного имени
function is_valid_domain() {
    [[ "$1" =~ ^([a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)+[a-zA-Z]{2,}$ ]]
}

# Проверка адреса e-mail
function is_valid_email() {
    [[ "$1" =~ ^[^@[:space:]]+@[^@[:space:]]+\.[a-zA-Z]{2,}$ ]]
}

# Выбор сайта из списка. Результат — в переменной SELECTED_SITE.
function choose_site() {
    local prompt="${1:-$(t sites.choose_default)}"
    local choice i

    get_sites_array
    if [[ ${#SITES_LIST[@]} -eq 0 ]]; then
        echo -e "\n   $(t sites.none_in "${BS_PATH_SITES}")"
        return 1
    fi

    echo ""
    for i in "${!SITES_LIST[@]}"; do
        printf '   %2d) %-32s (%s)\n' "$((i + 1))" "${SITES_LIST[$i]}" "$(get_site_type "${SITES_LIST[$i]}")"
    done
    echo ""
    read -r -p "   $(t sites.choose_suffix "${prompt}" "$(t common.cancel_hint)"): " choice

    [[ -z "$choice" || "$choice" == "0" ]] && return 1
    if ! [[ "$choice" =~ ^[0-9]+$ ]] || (( choice < 1 || choice > ${#SITES_LIST[@]} )); then
        echo "   $(t sites.invalid_number)"
        return 1
    fi

    SELECTED_SITE="${SITES_LIST[$((choice - 1))]}"
    return 0
}

function add_site() {
    clear
    echo -e "\n   $(t add.title)\n"

    local domain="" mode="full" path_site_from_links=""
    local db_name="" db_user="" db_password=""
    local ssl_lets_encrypt="N" ssl_lets_encrypt_www="N" ssl_lets_encrypt_email=""
    local redirect_to_https="N"
    local mode_choice base

    while true; do
        read -r -p "   $(t add.domain_prompt "$(t common.cancel_hint)")" domain
        [[ "$domain" == "0" ]] && return
        if is_valid_domain "$domain"; then
            break
        fi
        echo "   $(t add.invalid_domain)"
    done

    if [ -e "${BS_PATH_SITES}/${domain}" ]; then
        echo -e "\n   $(t add.dir_exists "${BS_PATH_SITES}/${domain}")"
        press_any_key_to_return_menu
        return
    fi

    echo ""
    echo "   $(t add.mode_title)"
    echo "     1) $(t add.mode_full)"
    echo "     2) $(t add.mode_link)"
    read_by_def "   $(t add.mode_prompt)" mode_choice "1"

    case "$mode_choice" in
        2|link) mode="link" ;;
        *) mode="full" ;;
    esac

    if [[ "$mode" == "link" ]]; then
        read_by_def "   $(t add.source_prompt "${BS_PATH_DEFAULT_SITE}")" path_site_from_links "$BS_PATH_DEFAULT_SITE"
        if [ ! -d "${path_site_from_links}/bitrix" ]; then
            echo -e "\n   $(t add.no_bitrix "${path_site_from_links}")"
            press_any_key_to_return_menu
            return
        fi
    else
        base="$(sanitize_name "$domain" "$BS_MAX_CHAR_DB_NAME")"
        db_name="${base}"
        db_user="${base}_u"

        read_by_def "   $(t add.db_name_prompt "${db_name}")" db_name "$db_name"
        read_by_def "   $(t add.db_user_prompt "${db_user}")" db_user "$db_user"

        if db_exists "$db_name"; then
            echo -e "\n   $(t add.db_exists "${db_name}")"
            press_any_key_to_return_menu
            return
        fi
        if user_exists "$db_user"; then
            echo -e "\n   $(t add.user_exists "${db_user}")"
            press_any_key_to_return_menu
            return
        fi

        db_password="$(generate_password "$BS_CHAR_DB_PASSWORD")"
    fi

    echo ""
    if confirm_action "$(t add.confirm_ssl)"; then
        ssl_lets_encrypt="Y"
        while true; do
            read -r -p "   $(t le.email_prompt)" ssl_lets_encrypt_email
            if is_valid_email "$ssl_lets_encrypt_email"; then
                break
            fi
            echo "   $(t common.invalid_email)"
        done
        if confirm_action "$(t add.confirm_www "${domain}")"; then
            ssl_lets_encrypt_www="Y"
        fi
    fi

    if confirm_action "$(t add.confirm_redirect)"; then
        redirect_to_https="Y"
    fi

    echo ""
    echo "   $(t common.check_params)"
    printf '     %s %s\n' "$(pad_right "$(t add.param_domain)" 16)" "${domain}"
    printf '     %s %s\n' "$(pad_right "$(t add.param_mode)" 16)" "${mode}"
    if [[ "$mode" == "link" ]]; then
        printf '     %s %s\n' "$(pad_right "$(t add.param_core)" 16)" "${path_site_from_links}"
    else
        printf '     %s %s\n' "$(pad_right "$(t add.param_db)" 16)" "$(t add.param_db_value "${db_name}" "${db_user}")"
    fi
    if [[ -n "$ssl_lets_encrypt_email" ]]; then
        printf '     %s %s\n' "$(pad_right "$(t add.param_ssl)" 16)" "$(t add.param_ssl_value_full "${ssl_lets_encrypt}" "${ssl_lets_encrypt_email}" "${ssl_lets_encrypt_www}")"
    else
        printf '     %s %s\n' "$(pad_right "$(t add.param_ssl)" 16)" "$(t add.param_ssl_value "${ssl_lets_encrypt}")"
    fi
    printf '     %s %s\n' "$(pad_right "$(t add.param_redirect)" 16)" "${redirect_to_https}"
    echo ""

    if ! confirm_action "$(t add.confirm_create "${domain}")"; then
        echo "   $(t common.cancelled)"
        press_any_key_to_return_menu
        return
    fi

    action_create_site
}

function delete_site() {
    clear
    echo -e "\n   $(t del.title)\n"
    echo "   $(t del.warning)"

    if ! choose_site "$(t del.choose)"; then
        press_any_key_to_return_menu
        return
    fi

    local site="$SELECTED_SITE"
    local full_path_site="${BS_PATH_SITES}/${site}"
    local type db_name="" db_user=""
    local confirm_text

    type="$(get_site_type "$site")"

    if [[ "$type" == "full" ]]; then
        get_site_db_data "$full_path_site"
        db_name="$SITE_DB_NAME"
        db_user="$SITE_DB_USER"
    fi

    echo ""
    printf '   %s %s\n' "$(pad_right "$(t del.param_site)" 12)" "$site"
    printf '   %s %s\n' "$(pad_right "$(t del.param_dir)" 12)" "$full_path_site"
    printf '   %s %s\n' "$(pad_right "$(t del.param_type)" 12)" "$type"
    if [[ -n "$db_name" ]]; then
        printf '   %s %s\n' "$(pad_right "$(t del.param_db)" 12)" "$(t del.param_db_value "$db_name" "${db_user:-$(t common.unknown)}")"
    fi
    echo ""
    read -r -p "   $(t del.confirm_prompt "${site}")" confirm_text

    if [[ "$confirm_text" != "$site" ]]; then
        echo "   $(t common.cancelled)"
        press_any_key_to_return_menu
        return
    fi

    action_delete_site
}

function get_lets_encrypt_certificate() {
    clear
    echo -e "\n   $(t le.title)\n"
    echo "   $(t le.http01)"

    if ! choose_site "$(t le.choose)"; then
        press_any_key_to_return_menu
        return
    fi

    local domain="$SELECTED_SITE"
    if [[ "$domain" == "$BS_DEFAULT_SITE_NAME" ]]; then
        bind_primary_portal
        press_any_key_to_return_menu
        return
    fi
    local path_site="${BS_PATH_SITES}/${domain}"
    local email="" is_www="N" redirect_to_https="N"

    while true; do
        read -r -p "   $(t le.email_prompt)" email
        if is_valid_email "$email"; then
            break
        fi
        echo "   $(t common.invalid_email)"
    done

    if confirm_action "$(t add.confirm_www "${domain}")"; then
        is_www="Y"
    fi

    if confirm_action "$(t add.confirm_redirect)"; then
        redirect_to_https="Y"
    fi

    if ! confirm_action "$(t le.confirm "${domain}")"; then
        echo "   $(t common.cancelled)"
        press_any_key_to_return_menu
        return
    fi

    action_get_lets_encrypt_certificate
}

function enable_or_disable_redirect_http_to_https() {
    clear
    echo -e "\n   $(t redir.title)\n"

    if ! choose_site "$(t redir.choose)"; then
        press_any_key_to_return_menu
        return
    fi

    local site="$SELECTED_SITE"
    local path_site="${BS_PATH_SITES}/${site}"
    local action="enable"

    if [ -f "${path_site}/.htsecure" ]; then
        echo -e "\n   $(t redir.enabled)"
        if ! confirm_action "$(t redir.confirm_disable "${site}")"; then
            echo "   $(t common.cancelled)"
            press_any_key_to_return_menu
            return
        fi
        action="disable"
    else
        echo -e "\n   $(t redir.disabled)"
        if ! confirm_action "$(t redir.confirm_enable "${site}")"; then
            echo "   $(t common.cancelled)"
            press_any_key_to_return_menu
            return
        fi
        action="enable"
    fi

    action_enable_or_disable_redirect_http_to_https
}

function change_php_version() {
    clear
    echo -e "\n   $(t php.title)\n"

    get_current_version_php
    get_available_version_php

    local new_version_php
    read -r -p "   $(t php.version_prompt "$(t common.cancel_hint)"): " new_version_php

    [[ -z "$new_version_php" || "$new_version_php" == "0" ]] && return

    local version_allowed=0
    local v
    for v in "${BS_PHP_SUPPORTED_VERSIONS[@]}"; do
        [[ "$new_version_php" == "$v" ]] && version_allowed=1 && break
    done
    if [[ $version_allowed -eq 0 ]]; then
        echo -e "\n   $(t php.unsupported "${new_version_php}" "${BS_PHP_SUPPORTED_VERSIONS[*]}")"
        press_any_key_to_return_menu
        return
    fi

    local candidate
    candidate="$(apt-cache policy "php${new_version_php}" 2>/dev/null | awk '/^[[:space:]]*Candidate:/{print $2; exit}')"
    if [[ -z "$candidate" || "$candidate" == "(none)" ]]; then
        echo -e "\n   $(t php.unavailable "${new_version_php}")"
        press_any_key_to_return_menu
        return
    fi

    if ! confirm_action "$(t php.confirm "${new_version_php}")"; then
        echo "   $(t common.cancelled)"
        press_any_key_to_return_menu
        return
    fi

    action_change_php_version "$new_version_php"
}

function settings_smtp_sites() {
    local command=""
    until [[ "$command" == "0" ]]; do
        clear
        echo -e "\n   $(t smtp.title)\n"
        echo "     1) $(t smtp.item_site)"
        echo "     2) $(t smtp.item_default)"
        echo "     3) $(t smtp.item_show)"
        echo "     0) $(t common.back_main)"
        echo ""
        echo -n "   $(t common.enter_command) "
        read -r command

        case "$command" in
            1) smtp_configure_account "site" ;;
            2) smtp_configure_account "default" ;;
            3) smtp_show_accounts ;;
            0|z|q) return ;;
            *) echo "   $(t common.unknown_command_short)"; sleep 2 ;;
        esac
    done
}

function smtp_show_accounts() {
    clear
    echo -e "\n   $(t smtp.saved "${BS_SMTP_FILE_SITES_CONFIG}")\n"

    if [ ! -f "$BS_SMTP_FILE_SITES_CONFIG" ]; then
        echo "   $(t smtp.no_file)"
    else
        local accounts
        accounts="$(grep -E '^account[[:space:]]+' "$BS_SMTP_FILE_SITES_CONFIG" 2>/dev/null | awk '{print $2}' | sort -u)"
        if [ -z "$accounts" ]; then
            echo "   $(t smtp.no_accounts)"
        else
            local account
            for account in $accounts; do
                echo "   - ${account}"
            done
        fi
    fi

    press_any_key_to_return_menu
}

# Режим: site — аккаунт с именем домена сайта, default — общий аккаунт.
function smtp_configure_account() {
    local mode="$1"
    local account_name=""

    clear
    echo -e "\n   $(t smtp.configure_title)\n"

    if [[ "$mode" == "site" ]]; then
        if ! choose_site "$(t smtp.choose_site)"; then
            press_any_key_to_return_menu
            return
        fi
        account_name="$SELECTED_SITE"
    else
        account_name="default"
    fi

    echo ""
    echo "   $(t smtp.account "${account_name}")"
    echo "   $(t smtp.account_note)"
    echo ""

    local smtp_host="" smtp_port="587" email_from="" is_auth="Y"
    local authentication_method="auto" login="" password="" enable_TLS="Y"

    while true; do
        read -r -p "   $(t smtp.host_prompt)" smtp_host
        [[ -n "$smtp_host" ]] && break
    done

    read_by_def "   $(t smtp.port_prompt)" smtp_port "587"

    local default_from="noreply@${account_name}"
    [[ "$account_name" == "default" ]] && default_from="noreply@localhost"
    read_by_def "   $(t smtp.from_prompt "${default_from}")" email_from "$default_from"

    if confirm_action "$(t smtp.confirm_auth)"; then
        is_auth="Y"
        read_by_def "   $(t smtp.auth_method_prompt)" authentication_method "auto"
        read -r -p "   $(t smtp.login_prompt)" login
        read -r -s -p "   $(t smtp.password_prompt)" password
        echo ""
    else
        is_auth="N"
    fi

    if ! confirm_action "$(t smtp.confirm_tls)"; then
        enable_TLS="N"
    fi

    echo ""
    echo "   $(t common.check_params)"
    printf '     %s %s\n' "$(pad_right "$(t smtp.param_account)" 14)" "${account_name}"
    printf '     %s %s\n' "$(pad_right "$(t smtp.param_server)" 14)" "${smtp_host}:${smtp_port}"
    printf '     %s %s\n' "$(pad_right "$(t smtp.param_from)" 14)" "${email_from}"
    if [[ "$is_auth" == "Y" ]]; then
        printf '     %s %s\n' "$(pad_right "$(t smtp.param_auth)" 14)" "$(t smtp.param_auth_on "${login}" "${authentication_method}")"
    else
        printf '     %s %s\n' "$(pad_right "$(t smtp.param_auth)" 14)" "$(t smtp.param_auth_off)"
    fi
    printf '     %s %s\n' "$(pad_right "$(t smtp.param_tls)" 14)" "${enable_TLS}"
    echo ""

    if ! confirm_action "$(t smtp.confirm_save)"; then
        echo "   $(t common.cancelled)"
        press_any_key_to_return_menu
        return
    fi

    action_settings_smtp_site
}

function install_postgres() {
    clear
    echo -e "\n   $(t postgres.title)\n"
    echo "   $(t postgres.note)"
    echo "   $(t postgres.preset_note)"
    echo ""
    echo "     1) $(t postgres.install)"
    echo "     2) $(t postgres.delete)"
    echo "     0) $(t common.back)"
    echo -n "   $(t common.enter_command) "
    local command
    read -r command

    case "$command" in
        1)
            if confirm_action "$(t postgres.confirm_install "${BS_POSTGRES_DATABASE}")"; then
                action_install_or_delete_postgresql install
            fi
            ;;
        2)
            echo -e "\n   ${C_RED}$(t postgres.delete_warning)${C_RESET}"
            if confirm_action "$(t postgres.confirm_delete)"; then
                action_install_or_delete_postgresql delete
            fi
            ;;
    esac
}

function install_sphinx() {
    clear
    echo -e "\n   $(t sphinx.title)\n"
    echo "     1) $(t sphinx.install)"
    echo "     2) $(t sphinx.delete)"
    echo "     0) $(t common.back)"
    echo -n "   $(t common.enter_command) "
    local command
    read -r command

    case "$command" in
        1)
            if confirm_action "$(t sphinx.confirm_install "${BS_SPHINX_PACKAGE}")"; then
                action_install_or_delete_sphinx install
            fi
            ;;
        2)
            if confirm_action "$(t sphinx.confirm_delete)"; then
                action_install_or_delete_sphinx delete
            fi
            ;;
    esac
}

function install_netdata() {
    clear
    echo -e "\n   $(t netdata.title)\n"
    echo "     1) $(t netdata.install)"
    echo "     2) $(t netdata.delete)"
    echo "     0) $(t common.back)"
    echo -n "   $(t common.enter_command) "
    local command
    read -r command

    case "$command" in
        1)
            if confirm_action "$(t netdata.confirm_install)"; then
                action_install_or_delete_netdata install
            fi
            ;;
        2)
            if confirm_action "$(t netdata.confirm_delete)"; then
                action_install_or_delete_netdata delete
            fi
            ;;
    esac
}

function install_file_conversion_server() {
    clear
    echo -e "\n   $(t conv.title)\n"
    echo "   $(t conv.note)"
    echo "   $(t conv.need_site)"
    echo ""
    echo "     1) $(t conv.install)"
    echo "     2) $(t conv.delete)"
    echo "     0) $(t common.back)"
    echo -n "   $(t common.enter_command) "
    local command
    read -r command
    local action=""

    case "$command" in
        1) action="install" ;;
        2) action="delete" ;;
        *) return ;;
    esac

    if ! choose_site "$(t conv.choose)"; then
        press_any_key_to_return_menu
        return
    fi

    domain="$SELECTED_SITE"
    full_path_site="${BS_PATH_SITES}/${domain}"

    local converter_portal_url="http://$domain" bound_domain
    if [[ "$domain" == "$BS_DEFAULT_SITE_NAME" ]] &&
        bound_domain="$(get_primary_portal_domain)" && [[ -n "$bound_domain" ]]; then
        converter_portal_url="https://$bound_domain"
    fi

    local action_label
    case "$action" in
        install) action_label="$(t conv.action_install)" ;;
        *)       action_label="$(t conv.action_delete)" ;;
    esac

    if ! confirm_action "$(t conv.confirm "${action_label}" "${domain}")"; then
        echo "   $(t common.cancelled)"
        press_any_key_to_return_menu
        return
    fi

    action_install_or_delete_file_conversion_server "$action" "$converter_portal_url"
}

# Приложения из стандартного репозитория: группа cms (CMS Bitrix) или b24 (CRM/Битрикс24)
function apps_menu() {
    local group="${1:-cms}"
    local title list_key group_key
    case "$group" in
        cms) title="$(t apps.title_cms)"; list_key="apps.cms_list"; group_key="apps.group_cms" ;;
        b24) title="$(t apps.title_b24)"; list_key="apps.b24_list"; group_key="apps.group_b24" ;;
        *) return ;;
    esac

    clear
    echo -e "\n   ${title}\n"
    echo "   $(t apps.note)"
    echo "   $(t "$list_key")"
    echo ""
    echo "     1) $(t apps.install)"
    echo "     2) $(t apps.delete)"
    echo "     0) $(t common.back)"
    echo -n "   $(t common.enter_command) "
    local command
    read -r command

    case "$command" in
        1)
            if confirm_action "$(t apps.confirm_install "$(t "$group_key")")"; then
                action_install_or_delete_apps "$group" install
            fi
            ;;
        2)
            if confirm_action "$(t apps.confirm_delete "$(t "$group_key")")"; then
                action_install_or_delete_apps "$group" delete
            fi
            ;;
        *) return ;;
    esac
}

# memcached: сервер кэша + PHP-расширение
function install_memcached() {
    clear
    echo -e "\n   $(t memcached.title)\n"
    echo "   $(t memcached.note)"
    echo "   $(t memcached.listening)"
    echo ""
    echo "     1) $(t memcached.install)"
    echo "     2) $(t memcached.delete)"
    echo "     0) $(t common.back)"
    echo -n "   $(t common.enter_command) "
    local command
    read -r command

    case "$command" in
        1)
            if confirm_action "$(t memcached.confirm_install)"; then
                action_install_or_delete_memcached install
            fi
            ;;
        2)
            if confirm_action "$(t memcached.confirm_delete)"; then
                action_install_or_delete_memcached delete
            fi
            ;;
        *) return ;;
    esac
}

# Скрипт восстановления restore.php: размещение/удаление только по запросу
function manage_restore_script() {
    clear
    echo -e "\n   $(t restore.title)\n"
    echo -e "   ${C_RED}$(t restore.note)${C_RESET}"
    echo "   $(t restore.note2)"
    echo ""
    echo "     1) $(t restore.place)"
    echo "     2) $(t restore.remove)"
    echo "     0) $(t common.back)"
    echo -n "   $(t common.enter_command) "
    local command
    read -r command

    local action=""
    case "$command" in
        1) action="place" ;;
        2) action="remove" ;;
        *) return ;;
    esac

    if ! choose_site "$(t restore.choose)"; then
        press_any_key_to_return_menu
        return
    fi

    if [ "$action" = "place" ]; then
        if ! confirm_action "$(t restore.confirm_place "${SELECTED_SITE}")"; then
            echo "   $(t common.cancelled)"
            press_any_key_to_return_menu
            return
        fi
    else
        if ! confirm_action "$(t restore.confirm_remove "${SELECTED_SITE}")"; then
            echo "   $(t common.cancelled)"
            press_any_key_to_return_menu
            return
        fi
    fi

    action_manage_restore_script "$action"
}

# Push&Pull: статус, проверка публикации, сертификат, отдельный домен
function push_menu() {
    clear
    echo -e "\n   $(t push.title)\n"

    local svc_state
    svc_state="$(systemctl is-active "${BS_PUSH_SERVER_SERVICE_NAME}" 2>/dev/null || true)"
    if [ -z "$svc_state" ]; then
        echo "   $(t push.not_installed "${BS_PUSH_SERVER_SERVICE_NAME}")"
        press_any_key_to_return_menu
        return
    fi

    echo "   $(t push.status "${BS_PUSH_SERVER_SERVICE_NAME}" "${svc_state}" \
        "${BS_PUSH_SERVER_PUB_PORT}" "${BS_PUSH_SERVER_SUB_PORT}" "${BS_PUSH_SERVER_CONFIG}")"
    echo "   $(t push.domain_note "${BS_PUSH_SERVER_PUB_PATH}" "${BS_PUSH_SERVER_PUB_PORT}" \
        "${BS_PUSH_SERVER_SUBWS_PATH}" "${BS_PUSH_SERVER_SUB_PORT}")"
    echo ""
    echo "     1) $(t push.check)"
    echo "     2) $(t push.cert)"
    echo "     3) $(t push.domain)"
    echo "     0) $(t common.back)"
    echo -n "   $(t common.enter_command) "
    local command
    read -r command

    case "$command" in
        1) push_check_publication ;;
        2) push_check_certificate ;;
        3) push_set_domain ;;
        *) return ;;
    esac
}

# Внешние клиенты используют HTTPS WebSocket, публикация PHP идёт через localhost.
function push_check_publication() {
    if ! choose_site "$(t push.choose_site)"; then
        press_any_key_to_return_menu
        return
    fi

    local domain="$SELECTED_SITE" code
    if [[ "$domain" == "$BS_DEFAULT_SITE_NAME" ]]; then
        domain="$(get_primary_portal_domain)" || domain=""
    fi
    if [[ -z "$domain" ]]; then
        printf '   %s\n' "$(t pool.use_wizard)"
    else
        code="$(curl -sS -o /dev/null -m 10 -w '%{http_code}' \
            "https://${domain}${BS_PUSH_SERVER_SUBWS_PATH}" 2>/dev/null)" || code=000
        case "$code" in
            400|426) printf '   %s\n' "$(t push.result_ok "$domain" "$BS_PUSH_SERVER_SUBWS_PATH" "$code")" ;;
            *) printf '   %s\n' "$(t push.result_fail "$domain" "$BS_PUSH_SERVER_SUBWS_PATH" "$code")" ;;
        esac
    fi
    code="$(curl -sS -o /dev/null -m 10 -w '%{http_code}' \
        'http://127.0.0.1:8895/bitrix/pub/' 2>/dev/null)" || code=000
    printf '   %s\n' "$(t push.local_http "$code")"
    press_any_key_to_return_menu
}

# Срок и издатель сертификата домена публикации
function push_check_certificate() {
    if ! choose_site "$(t push.choose_site)"; then
        press_any_key_to_return_menu
        return
    fi

    local domain="$SELECTED_SITE" info issuer end_date days_left end_ts now_ts
    if [[ "$domain" == "$BS_DEFAULT_SITE_NAME" ]]; then
        domain="$(get_primary_portal_domain)" || domain=""
        if [[ -z "$domain" ]]; then
            printf '   %s\n' "$(t pool.use_wizard)"
        else
            local pem="/etc/letsencrypt/live/bitrixvm-pool-$domain/fullchain.pem"
            printf '   %s\n' "$(t pool.current "$domain")"
            openssl x509 -in "$pem" -noout -issuer -enddate || true
        fi
        press_any_key_to_return_menu
        return
    fi
    info="$(echo | timeout 10 openssl s_client -servername "$domain" -connect "${domain}:443" 2>/dev/null \
        | openssl x509 -noout -issuer -enddate 2>/dev/null)"

    if [ -z "$info" ]; then
        echo -e "\n   $(t push.cert_none "$domain")"
    else
        issuer="$(printf '%s\n' "$info" | sed -n 's/^issuer=//p' | head -1)"
        end_date="$(printf '%s\n' "$info" | sed -n 's/^notAfter=//p' | head -1)"
        end_ts="$(date -d "$end_date" +%s 2>/dev/null || echo 0)"
        now_ts="$(date +%s)"
        days_left="$(( (end_ts - now_ts) / 86400 ))"
        echo -e "\n   $(t push.cert_info "$domain" "$issuer" "$end_date" "$days_left")"
    fi

    if confirm_action "$(t push.cert_offer "$domain")"; then
        ssl_lets_encrypt="Y"
        ssl_lets_encrypt_www="N"
        read -r -p "   $(t le.email_prompt): " ssl_lets_encrypt_email
        domain="$domain"
        if is_valid_email "$ssl_lets_encrypt_email"; then
            action_get_lets_encrypt_certificate
            return
        fi
        echo "   $(t common.invalid_email)"
    fi

    press_any_key_to_return_menu
}

# Отдельный домен публикации push&pull
function push_set_domain() {
    local push_domain
    read -r -p "   $(t push.domain_prompt "$(t common.cancel_hint)"): " push_domain
    [[ -z "$push_domain" || "$push_domain" == "0" ]] && return

    if ! is_valid_domain "$push_domain"; then
        echo -e "\n   $(t add.invalid_domain)"
        press_any_key_to_return_menu
        return
    fi

    # Сертификат: для домена публикации или указанный вручную
    push_cert_path=""
    push_key_path=""
    if [ ! -f "${BS_PATH_NGINX}/ssl_conf/ssl_${push_domain}.conf" ]; then
        echo ""
        echo "   $(t push.cert_missing "$push_domain")"
        read_by_def "   $(t push.cert_path_prompt "${BS_PATH_NGINX}/ssl/default.pem")" push_cert_path "${BS_PATH_NGINX}/ssl/default.pem"
        read_by_def "   $(t push.key_path_prompt "${BS_PATH_NGINX}/ssl/default.key")" push_key_path "${BS_PATH_NGINX}/ssl/default.key"

        if [ ! -f "$push_cert_path" ] || [ ! -f "$push_key_path" ]; then
            echo -e "\n   $(t push.cert_invalid)"
            press_any_key_to_return_menu
            return
        fi
    fi

    if ! confirm_action "$(t push.domain_confirm "$push_domain")"; then
        echo "   $(t common.cancelled)"
        press_any_key_to_return_menu
        return
    fi

    action_settings_push_server
}

# Применение имени хоста: hostnamectl + строка 127.0.1.1 в /etc/hosts
function apply_hostname() {
    local new_name="$1"
    [ -n "$new_name" ] || return 1

    hostnamectl set-hostname "${new_name}" 2>/dev/null || return 1

    local short_name="${new_name%%.*}"
    if grep -qE "^127\.0\.1\.1[[:space:]]" /etc/hosts; then
        sed -i -E "s|^127\.0\.1\.1[[:space:]]+.*|127.0.1.1\t${new_name} ${short_name}|" /etc/hosts
    else
        printf '127.0.1.1\t%s %s\n' "${new_name}" "${short_name}" >> /etc/hosts
    fi
    SERVER_HOSTNAME="${new_name}"
    return 0
}

# Имя хоста сервера (hostnamectl + /etc/hosts)
function server_hostname() {
    clear
    echo -e "\n   $(t hostname.title)\n"
    local current
    current="$(hostname -f 2>/dev/null || cat /etc/hostname 2>/dev/null)"
    echo "   $(t hostname.current "${current}")"
    echo ""

    local new_name
    read -r -p "   $(t hostname.prompt "$(t common.cancel_hint)"): " new_name
    [[ -z "$new_name" || "$new_name" == "0" ]] && return

    if ! [[ "$new_name" =~ ^[a-zA-Z0-9]([a-zA-Z0-9.-]*[a-zA-Z0-9])?$ ]]; then
        echo -e "\n   $(t hostname.invalid)"
        press_any_key_to_return_menu
        return
    fi

    if ! confirm_action "$(t hostname.confirm "${new_name}")"; then
        echo "   $(t common.cancelled)"
        press_any_key_to_return_menu
        return
    fi

    if apply_hostname "${new_name}"; then
        echo -e "\n   $(t hostname.done "${new_name}")"
    else
        echo -e "\n   $(t hostname.failed)" >&2
    fi

    press_any_key_to_return_menu
}

# Первый запуск окружения: имя хоста и создание первого сайта (пула).
# Показывается только один раз — маркер /root/.vm_menu_first_run.
function first_run_setup() {
    [ -f "${BS_FIRST_RUN_MARKER}" ] && return 0

    get_sites_array
    if (( ${#SITES_LIST[@]} > 0 )); then
        touch "${BS_FIRST_RUN_MARKER}" 2>/dev/null || true
        return 0
    fi

    clear
    echo -e "\n   ${C_BOLD}${C_CYAN}$(t boot.first_run_title)${C_RESET}\n"
    echo "   $(t boot.first_run_intro)"
    echo ""

    # Шаг 1 — имя хоста сервера
    echo "   ${C_BOLD}$(t boot.first_run_hostname)${C_RESET}"
    local current_host new_host
    current_host="$(hostname -f 2>/dev/null || cat /etc/hostname 2>/dev/null)"
    echo "   $(t hostname.current "${current_host}")"
    read -r -p "   $(t hostname.prompt "$(t boot.first_run_skip)"): " new_host

    if [ -n "${new_host}" ] && [ "${new_host}" != "0" ]; then
        if [[ "${new_host}" =~ ^[a-zA-Z0-9]([a-zA-Z0-9.-]*[a-zA-Z0-9])?$ ]]; then
            apply_hostname "${new_host}" && echo "   $(t hostname.done "${new_host}")"
        else
            echo "   $(t hostname.invalid)"
        fi
    fi

    echo ""
    echo "   ${C_BOLD}$(t boot.first_run_site)${C_RESET}"
    echo ""

    # Шаг 2 — существующий мастер создания сайта (домен, режим, БД, SSL)
    add_site

    get_sites_array
    if (( ${#SITES_LIST[@]} > 0 )); then
        touch "${BS_FIRST_RUN_MARKER}" 2>/dev/null || true
        echo ""
        echo "   $(t boot.first_run_done "${#SITES_LIST[@]}")"
        press_any_key_to_return_menu
    fi
}

function show_help() {
    clear
    i18n_help_text

    press_any_key_to_return_menu
}

function update_server() {
    clear
    if ! confirm_action "$(t upd.confirm_pkgs)"; then
        echo "   $(t common.cancelled)"
        press_any_key_to_return_menu
        return
    fi
    action_update_server
}

function change_menu_language() {
    local choice language
    read -r -p "   $(t language.prompt)" choice || return 0
    case "$choice" in 1) language=ru ;; 2) language=en ;; 3) language=auto ;; *) return 0 ;; esac
    if save_menu_language "$language"; then
        unset BS_MENU_LANG
        i18n_init
        printf '   %s\n' "$(t language.saved)"
    else
        printf '   %s\n' "$(t language.failed)" >&2
    fi
    press_any_key_to_return_menu
}

function show_service_diagnostics() {
    clear
    printf '\n   %s\n   %s\n' "$(t diag.title)" "$(t diag.columns)"
    print_service_resources
    printf '\n   %s\n' "$(t diag.failed_units)"
    local -a failed=()
    mapfile -t failed < <(list_failed_units)
    local i choice
    if (( ${#failed[@]} == 0 )); then
        printf '   %s\n' "$(t diag.no_failed)"
        press_any_key_to_return_menu
        return
    fi
    for i in "${!failed[@]}"; do
        printf '   %d) %s\n' "$((i + 1))" "${failed[i]}"
    done
    read -r -p "   $(t diag.unit_prompt)" choice || return
    if [[ "$choice" =~ ^[1-9][0-9]{0,3}$ ]] && (( choice <= ${#failed[@]} )); then
        journalctl -b --unit "${failed[choice-1]}" --lines 25 --no-pager -o short-iso ||
            printf '   %s\n' "$(t diag.no_journal)"
        press_any_key_to_return_menu
    fi
}

function bind_primary_portal() {
    local domain current email www=false
    current="$(get_primary_portal_domain)"
    printf '\n   %s\n' "$(t pool.title)"
    read -r -p "   $(t pool.domain "${current:-example.com}")" domain || return
    domain="${domain:-$current}"
    if ! is_valid_domain "$domain"; then
        printf '   %s\n' "$(t add.invalid_domain)"
        return 1
    fi
    domain="${domain,,}"
    if confirm_action "$(t pool.www "$domain")"; then www=true; fi
    read -r -p "   $(t pool.email)" email || return
    if [[ -n "$email" ]] && ! is_valid_email "$email"; then
        printf '   %s\n' "$(t common.invalid_email)"
        return 1
    fi
    confirm_action "$(t pool.confirm "$domain" "$BS_PATH_DEFAULT_SITE")" || return 0
    local vars
    vars="$(jq -cn --arg domain "$domain" --arg email "$email" --argjson www "$www" \
        --arg path "$BS_PATH_DEFAULT_SITE" \
        '{pool_domain:$domain, pool_email:$email, pool_www:$www, pool_document_root:$path}')" || return 1
    if run_menu_playbook "$dir/$BS_PATH_ANSIBLE_PLAYBOOKS/bind_primary_portal.yaml" \
         $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS -e "$vars"; then
        printf '   %s\n' "$(t pool.ok)"
    else
        printf '   %s\n' "$(t pool.fail)"
        return 1
    fi
}

# Подоболочка ограничивает действие trap текущим замером.
function disk_benchmark() (
    local disks free_root free_ram ram_dir="" test_dir="" write_rate read_rate
    disks="$(get_root_disks)" || disks=""
    printf '\n   %s\n' "$(t diskbench.title)"
    printf '   %s\n' "${disks:-$(t status.device_unknown)}"

    free_root="$(LC_ALL=C df -Pk / | awk 'NR==2 {print $4}')"
    free_ram="$(LC_ALL=C df -Pk /dev/shm | awk 'NR==2 {print $4}')"
    if [[ ! "$free_root" =~ ^[0-9]+$ || ! "$free_ram" =~ ^[0-9]+$ ]] ||
        (( free_root < 262144 || free_ram < 163840 )); then
        printf '   %s\n' "$(t diskbench.space)"
        return 1
    fi
    if [[ "$(findmnt -n -o FSTYPE --target /dev/shm 2>/dev/null)" != tmpfs ]]; then
        printf '   %s\n' "$(t diskbench.tmpfs)"
        return 1
    fi
    if ! confirm_action "$(t diskbench.confirm)"; then
        printf '   %s\n' "$(t common.cancelled)"
        return 0
    fi

    trap '[[ -z "$ram_dir" ]] || rm -rf -- "$ram_dir"
          [[ -z "$test_dir" ]] || rm -rf -- "$test_dir"' EXIT
    trap 'exit 1' HUP INT TERM
    if ! ram_dir="$(mktemp -d /dev/shm/.bitrixvm-disk.XXXXXX)" ||
        ! test_dir="$(mktemp -d /.bitrixvm-disk.XXXXXX)" ||
        ! timeout --kill-after=3s 30s dd if=/dev/urandom of="$ram_dir/input" bs=1M count=128 status=none; then
        printf '   %s\n' "$(t diskbench.prepare_failed)"
        return 1
    fi

    if write_rate="$(get_disk_benchmark_rate if="$ram_dir/input" of="$test_dir/sample" oflag=direct conv=fdatasync)"; then
        printf '   %s\n' "$(t diskbench.write "$write_rate")"
    else
        printf '   %s\n' "$(t diskbench.write_failed)"
        return 1
    fi
    if read_rate="$(get_disk_benchmark_rate if="$test_dir/sample" of=/dev/null iflag=direct)"; then
        printf '   %s\n' "$(t diskbench.read "$read_rate")"
    else
        printf '   %s\n' "$(t diskbench.read_failed)"
        return 1
    fi

    case "$disks" in
        *$'\n'*) printf '   %s\n' "$(t diskbench.multiple)" ;;
        *' · NVMe'|*' · SATA'|*' · SAS'|*' · ATA')
            printf '   %s\n' "$(t diskbench.visible)" ;;
        *) printf '   %s\n' "$(get_disk_performance_profile "$read_rate")" ;;
    esac
)

function update_menu() {
    clear
    if ! confirm_action "$(t upd.confirm_menu)"; then
        echo "   $(t common.cancelled)"
        press_any_key_to_return_menu
        return
    fi
    action_update_menu
}

# Function to sanitize and limit the length of names
sanitize_name() {
    local input="$1"
    local max_length="$2"
    local translator
    local sanitized

    translator="${dir_helpers:-${dir}/../helpers}/perl/translate.pl"

    if [[ -x "$translator" ]]; then
        sanitized="$(printf '%s' "$input" | sed 's/-//g' | sed 's/\./_/g' | "$translator")"
    else
        sanitized="$(printf '%s' "$input" | sed 's/-//g' | sed 's/\./_/g')"
    fi

    # Имя БД/пользователя MySQL: только строчные латинские буквы, цифры и _
    sanitized="$(printf '%s' "$sanitized" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9_')"
    sanitized="$(cut -c-"$max_length" <<< "$sanitized")"
    sanitized="${sanitized%_}"
    sanitized="${sanitized#_}"

    if [[ -z "$sanitized" ]]; then
        sanitized="site_$(generate_random_hash)"
    fi

    printf "%s" "$sanitized"
}

# Function to check if a MySQL database exists
db_exists() {
    local db_name="$1"
    if ! $BS_MYSQL_CMD -e "USE ${db_name}" 2>/dev/null; then
        return 1
    fi
    return 0
}

# Function to check if a MySQL user exists
user_exists() {
    local db_user="$1"
    if ! $BS_MYSQL_CMD -e "SELECT 1 FROM mysql.user WHERE user = '${db_user}'" 2>/dev/null | grep -q 1; then
        return 1
    fi
    return 0
}

# Function to generate a random hash
generate_random_hash() {
    local hash_length=8
    local hash
    hash=$(openssl rand -hex "$hash_length")
    printf "%s" "$hash"
}

function reboot_server() {
  clear
  while true; do
    read -r -p "   $(t server.confirm_reboot)" answer
    case $answer in
        [Yy]* ) reboot; break;;
        [Nn]* ) break;;
        * ) echo "   $(t server.enter_yn)";;
    esac
  done
}

function power_off_server() {
  clear
  while true; do
    read -r -p "   $(t server.confirm_poweroff)" answer
    case $answer in
        [Yy]* ) poweroff; break;;
        [Nn]* ) break;;
        * ) echo "   $(t server.enter_yn)";;
    esac
  done
}
