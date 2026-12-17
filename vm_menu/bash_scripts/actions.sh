#!/bin/bash
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

source "$dir/i18n.sh"
[[ -n "${BS_MENU_LANG_CURRENT:-}" ]] || i18n_init

# Keep the verbose Ansible stream in a private directory for each menu operation.
run_menu_playbook() {
  local log_dir rc tracker_rc
  local -a statuses
  if ! log_dir=$(mktemp -d /root/bitrixvm-menu.XXXXXX); then
    printf '%s\n' "$(t tracker.log_error /root)" >&2
    return 1
  fi
  if ! (umask 077; touch "$log_dir/full.log" "$log_dir/success.log" "$log_dir/attention.log"); then
    printf '%s\n' "$(t tracker.log_error "$log_dir")" >&2
    return 1
  fi
  printf '\n   %s\n' "$(t tracker.logs "$log_dir")"

  # Keep both the command and logger exit codes, even with errexit/pipefail.
  if ANSIBLE_STDOUT_CALLBACK=default ANSIBLE_NOCOLOR=1 ANSIBLE_FORCE_COLOR=0 \
       ANSIBLE_DISPLAY_SKIPPED_HOSTS=true ANSIBLE_DISPLAY_OK_HOSTS=true PYTHONUNBUFFERED=1 \
       ansible-playbook "$@" 2>&1 | LC_ALL=C awk \
       -v full="$log_dir/full.log" -v ok="$log_dir/success.log" \
       -v attention="$log_dir/attention.log" -f "$dir/menu_tracker.awk"; then
    statuses=("${PIPESTATUS[@]}")
  else
    statuses=("${PIPESTATUS[@]}")
  fi
  rc=${statuses[0]}
  tracker_rc=${statuses[1]}
  if (( tracker_rc != 0 )); then
    printf '   %s\n' "$(t tracker.log_error "$log_dir")" >&2
    (( rc != 0 )) || rc=$tracker_rc
  fi
  if (( rc != 0 )); then
    printf 'EXIT_CODE %s\n' "$rc" >> "$log_dir/attention.log"
    printf '   %s\n' "$(t tracker.failed "$rc" "$log_dir/attention.log")" >&2
  else
    printf '   %s\n' "$(t tracker.done "$log_dir/attention.log")"
  fi
  return "$rc"
}

action_create_site(){
  pb=$(realpath "$dir/${BS_PATH_ANSIBLE_PLAYBOOKS}/${BS_ANSIBLE_PB_CREATE_SITE}")

  pb_redirect_http_to_https=$(realpath "$dir/${BS_PATH_ANSIBLE_PLAYBOOKS}/${BS_ANSIBLE_PB_ENABLE_OR_DISABLE_REDIRECT_HTTP_TO_HTTPS}")

  local rc=0
  run_menu_playbook "${pb}" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS \
  -e "domain=${domain} \
  mode=${mode} \
  db_name=${db_name} \
  db_user=${db_user} \
  db_password=${db_password} \
  db_character_set_server=${BS_DB_CHARACTER_SET_SERVER} \
  db_collation_server=${BS_DB_COLLATION} \
  path_site_from_links=${path_site_from_links} \
  menu_lang=${BS_MENU_LANG_CURRENT:-ru} \
  ssl_lets_encrypt=${ssl_lets_encrypt} \
  ssl_lets_encrypt_www=${ssl_lets_encrypt_www} \
  ssl_lets_encrypt_email=${ssl_lets_encrypt_email} \
  redirect_to_https=${redirect_to_https} \
  path_sites=${BS_PATH_SITES} \
  default_full_path_site=${BS_PATH_SITES}/${BS_DEFAULT_SITE_NAME} \
  site_links_resources=$(IFS=,; echo "${BS_SITE_LINKS_RESOURCES[*]}") \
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
  push_server_config=${BS_PUSH_SERVER_CONFIG} \
  pb_redirect_http_to_https=${pb_redirect_http_to_https} \
  ansible_run_playbooks_params=${BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS}" || rc=$?

  press_any_key_to_return_menu
  return "$rc"
}

action_check_new_version_menu(){
  local cache_dir=/root/.cache/debianbitrixvm
  local file_temp_config="$cache_dir/config"
  local file_new_version="$cache_dir/new-version"
  local current_time file_time temp_config new_version

  if [[ -z ${BS_REPOSITORY_URL_FILE_VERSION} ]] || [[ -z ${BS_REPOSITORY_URL} ]] || [[ -z ${BS_CHECK_UPDATE_MENU_MINUTES} ]]; then
      rm -f "$file_new_version"
      return
  fi

  (umask 077; mkdir -p "$cache_dir") || return 1
  current_time=$(date +%s)
  file_time=$(stat -c %Y "$file_temp_config" 2>/dev/null) || file_time=0
  if (( current_time - file_time >= BS_CHECK_UPDATE_MENU_MINUTES * 60 )); then
    temp_config="$(mktemp "$cache_dir/config.XXXXXX")" || return 1
    if curl -fsSL -m 5 -H 'Accept: application/vnd.github.raw' \
        -o "$temp_config" "$BS_REPOSITORY_URL_FILE_VERSION_API" 2>/dev/null ||
       curl -fsSL -m 5 -o "$temp_config" "${BS_REPOSITORY_URL_FILE_VERSION}?t=${current_time}" 2>/dev/null; then
      if grep -Eq '^BS_VERSION_MENU="[0-9]+\.[0-9]+\.[0-9]+"$' "$temp_config"; then
        mv -f "$temp_config" "$file_temp_config"
      fi
    fi
    rm -f "$temp_config"
  fi

  new_version=$(sed -n 's/^BS_VERSION_MENU="\([0-9][0-9.]*\)"$/\1/p' "$file_temp_config" 2>/dev/null)

  if [[ -z ${new_version} ]]; then
    rm -f "${file_new_version}"
    return;
  fi

  # Обновление предлагаем только если версия в репозитории СТРОГО НОВЕЕ локальной.
  # Иначе меню предлагало «обновление» на более старую версию (например, локально
  # 2.9.1, а в репозитории 2.9.0) — понижение версии недопустимо.
  if ! version_is_newer "${new_version}" "${BS_VERSION_MENU}"; then
    rm -f "${file_new_version}"
    return;
  fi

  echo "${new_version}" > "$file_new_version"
}

function action_update_menu() {
    # Запущенная копия может находиться в backup_vm_menu после обновления.
    # Открываем установленное меню по абсолютному пути из конфигурации.
    local menu_file="$BS_PATH_MENU_FILE"

    local update_rc=0
    local update_script
    if [[ -x /usr/local/bin/update_menu ]]; then
        /usr/local/bin/update_menu || update_rc=$?
    elif update_script="$(mktemp)"; then
        if curl -fsSL "${BS_URL_SCRIPT_UPDATE_MENU}?t=$(date +%s)" -o "$update_script" && [[ -s "$update_script" ]]; then
            bash "$update_script" || update_rc=$?
        else
            update_rc=1
        fi
        rm -f "$update_script"
    else
        update_rc=1
    fi

    if (( update_rc != 0 )); then
        echo ""
        echo "   $(t upd.failed "${update_rc}")"
        press_any_key_to_return_menu
        return "$update_rc"
    fi

    if [[ ! -f "$menu_file" ]]; then
        echo ""
        echo "   $(t upd.no_file "${menu_file}")"
        echo "   $(t upd.run_manual)"
        press_any_key_to_return_menu
        return 1
    fi

    # Не выходим в шелл: перезапускаем меню уже из обновлённой версии.
    echo ""
    echo "   $(t upd.restarting)"
    # Уведомление о новой версии и кэш проверки больше не актуальны
    rm -f /root/.cache/debianbitrixvm/{new-version,config}
    sleep 1
    exec "$menu_file"
}

function action_update_server() {
    apt update -y
    apt upgrade -y
    press_any_key_to_return_menu;
}

function action_change_php_version() {
    local new_version_php="${1:-}"
    local path_php="/etc/php/${new_version_php}"

    if [[ -z "$new_version_php" ]]; then
        echo "$(t php.no_version)"
        press_any_key_to_return_menu
        return 1
    fi

    if ! ls /etc/apt/sources.list.d/sury-php.list >/dev/null 2>&1; then
        echo "$(t php.no_repo)" >&2
        echo "$(t php.install_env)" >&2
        press_any_key_to_return_menu
        return 1
    fi

    echo -e "\n   $(t php.installing "${new_version_php}")\n"

    local install_php="${BS_PHP_INSTALL_TEMPLATE[*]}"
    install_php="${install_php//VER#0.0/${new_version_php}}"

    apt-get update -y >/dev/null 2>&1

    # shellcheck disable=SC2086
    if ! apt-get install -y ${install_php}; then
        echo -e "\n   $(t php.install_failed "${new_version_php}")" >&2
        press_any_key_to_return_menu
        return 1
    fi

    mkdir -p "${BS_PATH_PHP_LOG}"
    chown "${BS_USER_SERVER_SITES}:${BS_GROUP_USER_SERVER_SITES}" "${BS_PATH_PHP_LOG}" 2>/dev/null
    chmod 0775 "${BS_PATH_PHP_LOG}" 2>/dev/null

    # Конфигурация Bitrix (php.d из debian.zip) для выбранной версии PHP
    local tmp_dir
    tmp_dir="$(mktemp -d)"
    if vendor_get "${BS_VENDOR_BITRIX_CONFIGS:-files/bitrix-php-configs-debian.zip}" "${tmp_dir}/debian.zip" \
       && unzip -o -q "${tmp_dir}/debian.zip" -d "${tmp_dir}" 2>/dev/null; then
        if [ -d "${tmp_dir}/debian/php.d" ]; then
            rsync -a --force "${tmp_dir}/debian/php.d/" "${path_php}/mods-available/"
        fi
    else
        echo "   $(t php.cant_download_configs)"
    fi
    rm -rf "${tmp_dir}"

    ln -sf "${path_php}/mods-available/zbx-bitrix.ini" "${path_php}/apache2/conf.d/99-bitrix.ini"
    ln -sf "${path_php}/mods-available/zbx-bitrix.ini" "${path_php}/cli/conf.d/99-bitrix.ini"

    # Обязательные расширения Bitrix и типовых интеграций (intl, soap, bcmath,
    # imap, ssh2): включаем для CLI и Apache явно — пакеты версионных веток
    # могут стоять без символических ссылок в conf.d.
    if ((${#BS_PHP_EXTRA_MODULES[@]})); then
        phpenmod -v "${new_version_php}" "${BS_PHP_EXTRA_MODULES[@]}" 2>/dev/null || true
    fi

    # Отключаем все ранее включённые mod_php, включаем выбранную версию
    local module
    for module in "${BS_PATH_APACHE}"/mods-enabled/php*_module.load; do
        [ -e "$module" ] || continue
        module="$(basename "$module" _module.load)"
        a2dismod -f "$module" >/dev/null 2>&1
    done

    if ! a2enmod "php${new_version_php}" >/dev/null 2>&1; then
        echo -e "\n   $(t php.cant_enable_mod "${new_version_php}")" >&2
        press_any_key_to_return_menu
        return 1
    fi

    update-alternatives --set php "/usr/bin/php${new_version_php}" >/dev/null 2>&1
    if [ -x "/usr/bin/phar${new_version_php}" ]; then
        update-alternatives --set phar "/usr/bin/phar${new_version_php}" >/dev/null 2>&1
    fi
    if [ -x "/usr/bin/phar.phar${new_version_php}" ]; then
        update-alternatives --set phar.phar "/usr/bin/phar.phar${new_version_php}" >/dev/null 2>&1
    fi

    systemctl restart "${BS_SERVICE_APACHE_NAME}"
    systemctl restart "${BS_SERVICE_NGINX_NAME}"

    echo -e "\n   $(t php.done "$(php -r 'echo PHP_VERSION;' 2>/dev/null || t common.undefined)")"
    press_any_key_to_return_menu
}
action_get_lets_encrypt_certificate(){
  pb=$(realpath "$dir/${BS_PATH_ANSIBLE_PLAYBOOKS}/${BS_ANSIBLE_PB_GET_LETS_ENCRYPT_CERTIFICATE}")

  run_menu_playbook "${pb}" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS \
  -e "domain=${domain} \
  path_site=${path_site} \
  email=${email} \
  is_www=${is_www} \
  default_full_path_site=${BS_PATH_SITES}/${BS_DEFAULT_SITE_NAME} \
  path_nginx_sites_conf=${BS_PATH_NGINX_SITES_CONF} \
  service_nginx_name=${BS_SERVICE_NGINX_NAME} \
  user_server_sites=${BS_USER_SERVER_SITES} \
  group_user_server_sites=${BS_GROUP_USER_SERVER_SITES} \
  permissions_sites_files=${BS_PERMISSIONS_SITES_FILES} \
  redirect_to_https=${redirect_to_https}"

  press_any_key_to_return_menu;
}

action_enable_or_disable_redirect_http_to_https(){
  pb=$(realpath "$dir/${BS_PATH_ANSIBLE_PLAYBOOKS}/${BS_ANSIBLE_PB_ENABLE_OR_DISABLE_REDIRECT_HTTP_TO_HTTPS}")

  run_menu_playbook "${pb}" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS \
  -e "path_site=${path_site} \
  user_server_sites=${BS_USER_SERVER_SITES} \
  group_user_server_sites=${BS_GROUP_USER_SERVER_SITES} \
  permissions_sites_files=${BS_PERMISSIONS_SITES_FILES} \
  domain=${site} \
  action=${action}"

  press_any_key_to_return_menu;
}

action_emulate_bitrix_vm(){
  clear;

  if [[ -n "${!BS_VAR_NAME_BVM}" ]]; then
      echo "   $(t emul.off "${BS_VAR_NAME_BVM}")";
      sed -i "/export ${BS_VAR_NAME_BVM}/d" "$BS_VAR_PATH_FILE_BVM"
  else
      echo "export ${BS_VAR_NAME_BVM}=\"${BS_VAR_VALUE_BVM}\"" | tee -a "$BS_VAR_PATH_FILE_BVM" > /dev/null
      echo "   $(t emul.on "${BS_VAR_NAME_BVM}" "${BS_VAR_VALUE_BVM}")";
  fi

  systemctl restart "$BS_SERVICE_APACHE_NAME"
  press_any_key_to_return_menu;
}

# Удаление сайта.
# Переменные: site, full_path_site, type (full|link), db_name, db_user
action_delete_site(){
  local pb
  pb=$(realpath "$dir/${BS_PATH_ANSIBLE_PLAYBOOKS}/${BS_ANSIBLE_PB_DELETE_SITE}")

  run_menu_playbook "${pb}" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS \
  -e "site=${site} \
  full_path_site=${full_path_site} \
  type=${type} \
  db_name=${db_name:-} \
  db_user=${db_user:-} \
  user_server_sites=${BS_USER_SERVER_SITES} \
  path_nginx_sites_conf=${BS_PATH_NGINX_SITES_CONF} \
  path_nginx_sites_enabled=${BS_PATH_NGINX_SITES_ENABLED} \
  path_apache_sites_conf=${BS_PATH_APACHE_SITES_CONF} \
  path_apache_sites_enabled=${BS_PATH_APACHE_SITES_ENABLED} \
  service_nginx_name=${BS_SERVICE_NGINX_NAME} \
  service_apache_name=${BS_SERVICE_APACHE_NAME}"

  press_any_key_to_return_menu;
}

# Sphinx: action = install | delete
action_install_or_delete_sphinx(){
  local sphinx_action="${1:-}"
  local pb
  pb=$(realpath "$dir/${BS_PATH_ANSIBLE_PLAYBOOKS}/${BS_ANSIBLE_PB_INSTALL_OR_DELETE_SPHINX}")

  case "$sphinx_action" in
    install) sphinx_action="INSTALL" ;;
    delete)  sphinx_action="DELETE" ;;
    *) echo "$(t action.unknown_sphinx "${sphinx_action}")" >&2; return 1 ;;
  esac

  local rc=0
  run_menu_playbook "${pb}" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS \
  -e "sphinx_action=${sphinx_action} \
  sphinx_package=${BS_SPHINX_PACKAGE} \
  sphinx_service_name=${BS_SPHINX_SERVICE_NAME}" || rc=$?

  if (( rc != 0 )); then
      printf '\n   %s\n' "$(t sphinx.failed "$rc")" >&2
  elif [[ "$sphinx_action" == INSTALL ]]; then
      printf '\n   %s\n' "$(t sphinx.ready)"
  fi
  press_any_key_to_return_menu
  return "$rc"
}

# Netdata: action = install | delete
action_install_or_delete_netdata(){
  local netdata_action="${1:-}"
  local pb
  pb=$(realpath "$dir/${BS_PATH_ANSIBLE_PLAYBOOKS}/${BS_ANSIBLE_PB_INSTALL_OR_DELETE_NETDATA}")

  case "$netdata_action" in
    install) netdata_action="INSTALL" ;;
    delete)  netdata_action="DELETE" ;;
    *) echo "$(t action.unknown_netdata "${netdata_action}")" >&2; return 1 ;;
  esac

  run_menu_playbook "${pb}" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS \
  -e "netdata_action=${netdata_action} \
  service_nginx_name=${BS_SERVICE_NGINX_NAME} \
  group_user_server_sites=${BS_GROUP_USER_SERVER_SITES}"

  press_any_key_to_return_menu;
}

# Сервер конвертации файлов (transformer): action = install | delete
# Переменные: domain, full_path_site
action_install_or_delete_file_conversion_server(){
  local file_conversion_server_action="${1:-}"
  local portal_url="${2:-http://$domain}" portal_host converted_rc=0
  portal_host="${portal_url#*://}"
  local pb
  pb=$(realpath "$dir/${BS_PATH_ANSIBLE_PLAYBOOKS}/${BS_ANSIBLE_PB_INSTALL_OR_DELETE_FILE_CONVERSION_SERVER}")

  case "$file_conversion_server_action" in
    install) file_conversion_server_action="INSTALL" ;;
    delete)  file_conversion_server_action="DELETE" ;;
    *) echo "$(t action.unknown_conv "${file_conversion_server_action}")" >&2; return 1 ;;
  esac

  local extra_vars
  extra_vars="$(jq -cn \
    --arg action "$file_conversion_server_action" --arg domain "$domain" \
    --arg portal_url "$portal_url" --arg portal_host "$portal_host" \
    --arg root "$full_path_site" --arg owner "$BS_USER_SERVER_SITES" \
    --arg group "$BS_GROUP_USER_SERVER_SITES" --arg broker_user "$BS_TRANSFORMER_RABBITMQ_USER" \
    --arg apache "$BS_SERVICE_APACHE_NAME" \
    '{file_conversion_server_action:$action, domain:$domain, transformer_portal_url:$portal_url,
      full_path_site:$root, bx_transformer_bx_ansible_owner:$owner, bx_transformer_bx_ansible_group:$group,
      bx_transformer_bx_ansible_executer:$owner, bx_transformer_rabbitmq_user:$broker_user,
      bx_transformer_domains:[$portal_host], user_server_sites:$owner, service_apache_name:$apache}')" || return 1
  run_menu_playbook "$pb" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS -e "$extra_vars" || converted_rc=$?

  if (( converted_rc != 0 )); then
      printf '\n   %s\n' "$(t conv.failed "$converted_rc")" >&2
  elif [[ "$file_conversion_server_action" == INSTALL ]]; then
      if [[ "$(get_service_state transformer)" == active ]]; then
          printf '\n   %s\n' "$(t conv.ready)"
      elif [[ -f /var/lib/bitrixvm-transformer.pending ]] && ! transformer_portal_files_ready "$full_path_site"; then
          printf '\n   %s\n' "$(t conv.pending)"
      else
          printf '\n   %s\n' "$(t conv.worker_failed)" >&2
          converted_rc=1
      fi
  fi
  press_any_key_to_return_menu
  return "$converted_rc"
}

# PostgreSQL: action = install | delete
action_install_or_delete_postgresql(){
  local postgres_action="${1:-}"
  local pb
  pb=$(realpath "$dir/${BS_PATH_ANSIBLE_PLAYBOOKS}/${BS_ANSIBLE_PB_INSTALL_OR_DELETE_POSTGRESQL}")

  case "$postgres_action" in
    install) postgres_action="INSTALL" ;;
    delete)  postgres_action="DELETE" ;;
    *) echo "$(t action.unknown_postgres "${postgres_action}")" >&2; return 1 ;;
  esac

  run_menu_playbook "${pb}" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS \
  -e "postgres_action=${postgres_action} \
  postgres_preset=${BS_POSTGRES_PRESET} \
  postgres_database=${BS_POSTGRES_DATABASE} \
  postgres_user=${BS_POSTGRES_USER} \
  php_version=${CURRENT_PHP_VERSION:-} \
  service_apache_name=${BS_SERVICE_APACHE_NAME} \
  menu_lang=${BS_MENU_LANG_CURRENT:-ru}"

  press_any_key_to_return_menu;
}

# Приложения Bitrix CMS / Битрикс24: action = install | delete, group = cms | b24
# Ставятся только пакеты, реально присутствующие в подключённых репозиториях
# (в элементе списка допустимы альтернативы через «|»: "wkhtmltopdf|weasyprint").
action_install_or_delete_apps(){
  local apps_group="${1:-cms}" apps_action="${2:-install}" item candidate selected
  local -a items=() candidates=() packages=() missing=()
  local -A shared=()
  case "$apps_group" in
    cms) items=("${BS_APPS_BITRIX_CMS[@]}") ;;
    b24) items=("${BS_APPS_BITRIX24[@]}") ;;
    *) printf '%s\n' "$(t apps.unknown_group "$apps_group")" >&2; return 1 ;;
  esac

  # Общие для CMS и CRM пакеты управляются удалением из группы CMS.
  if [[ "$apps_action" == delete ]]; then
    for item in "${BS_APPS_BITRIX_CMS[@]}"; do
      IFS='|' read -r -a candidates <<< "$item"
      for candidate in "${candidates[@]}"; do shared["$candidate"]=1; done
    done
    if [[ "$apps_group" == cms ]]; then
      for item in "${BS_APPS_BITRIX24[@]}"; do
        IFS='|' read -r -a candidates <<< "$item"
        for candidate in "${candidates[@]}"; do
          if [[ -z "${shared[$candidate]:-}" ]] && package_is_installed "$candidate"; then
            printf '\n   %s\n' "$(t apps.shared_in_use)"
            press_any_key_to_return_menu
            return 0
          fi
        done
      done
    fi
  fi

  for item in "${items[@]}"; do
    IFS='|' read -r -a candidates <<< "$item"
    selected=""
    for candidate in "${candidates[@]}"; do
      if package_is_installed "$candidate"; then
        if [[ "$apps_action" == install ]]; then
          selected="$candidate"
          break
        elif [[ "$apps_group" == cms || -z "${shared[$candidate]:-}" ]]; then
          packages+=("$candidate")
        fi
      fi
    done
    if [[ "$apps_action" == install ]]; then
      if [[ -z "$selected" ]]; then
        for candidate in "${candidates[@]}"; do
          if package_has_apt_candidate "$candidate"; then
            selected="$candidate"
            break
          fi
        done
      fi
      if [[ -n "$selected" ]]; then packages+=("$selected"); else missing+=("$item"); fi
    fi
  done

  if (( ${#missing[@]} )); then
    printf '\n   %s\n' "$(t apps.unavailable "${missing[*]}")"
  fi
  if (( ${#packages[@]} == 0 )); then
    if [[ "$apps_action" == delete ]]; then
      printf '\n   %s\n' "$(t apps.nothing_to_remove)"
      press_any_key_to_return_menu
      return 0
    fi
    printf '\n   %s\n' "$(t apps.nothing_found)"
    press_any_key_to_return_menu
    return 1
  fi

  local pb extra_vars rc=0
  pb="$(realpath "$dir/$BS_PATH_ANSIBLE_PLAYBOOKS/$BS_ANSIBLE_PB_INSTALL_OR_DELETE_APPS")" || return 1
  extra_vars="$(jq -cn --arg action "${apps_action^^}" --args       '{apps_packages:$ARGS.positional,apps_action:$action}' "${packages[@]}")" || return 1
  run_menu_playbook "$pb" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS -e "$extra_vars" || rc=$?
  if (( rc != 0 )); then
    printf '\n   %s\n' "$(t apps.failed "$rc")" >&2
  elif [[ "$apps_action" == install ]]; then
    printf '\n   %s\n' "$(t apps.verified "${packages[*]}")"
  fi
  press_any_key_to_return_menu
  return "$rc"
}

# memcached + PHP-расширение memcached: action = install | delete
action_install_or_delete_memcached(){
  local memcached_action="${1:-install}"
  local pb
  pb=$(realpath "$dir/${BS_PATH_ANSIBLE_PLAYBOOKS}/${BS_ANSIBLE_PB_INSTALL_OR_DELETE_MEMCACHED}")

  case "$memcached_action" in
    install) memcached_action="INSTALL" ;;
    delete)  memcached_action="DELETE" ;;
    *) echo "$(t action.unknown_memcached "${memcached_action}")" >&2; return 1 ;;
  esac

  run_menu_playbook "${pb}" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS \
  -e "memcached_action=${memcached_action} \
  php_version=${CURRENT_PHP_VERSION:-} \
  memcached_package=${BS_MEMCACHED_PACKAGE} \
  memcached_extension=${BS_MEMCACHED_PHP_EXTENSION} \
  service_apache_name=${BS_SERVICE_APACHE_NAME} \
  menu_lang=${BS_MENU_LANG_CURRENT:-ru}"

  press_any_key_to_return_menu;
}

# Скрипт восстановления restore.php: action = place | remove
# Размещает файл в каталоге сайта только по запросу и удаляет после восстановления
action_manage_restore_script(){
  local restore_action="${1:-}"
  local pb
  pb=$(realpath "$dir/${BS_PATH_ANSIBLE_PLAYBOOKS}/${BS_ANSIBLE_PB_MANAGE_RESTORE_SCRIPT}")

  case "$restore_action" in
    place)  restore_action="PLACE" ;;
    remove) restore_action="REMOVE" ;;
    *) echo "$(t action.unknown_restore "${restore_action}")" >&2; return 1 ;;
  esac

  run_menu_playbook "${pb}" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS \
  -e "restore_script_action=${restore_action} \
  site=${SELECTED_SITE} \
  path_sites=${BS_PATH_SITES} \
  user_server_sites=${BS_USER_SERVER_SITES} \
  group_user_server_sites=${BS_GROUP_USER_SERVER_SITES} \
  restore_script_url=${BS_RESTORE_SCRIPT_URL} \
  menu_lang=${BS_MENU_LANG_CURRENT:-ru}"

  press_any_key_to_return_menu;
}

# Автообновление меню: включить (crontab, раз в сутки) или выключить
action_toggle_menu_autoupdate(){
  local current_crontab new_crontab rc=0

  if menu_autoupdate_enabled; then
    current_crontab="$(crontab -l 2>/dev/null)"
    new_crontab="$(printf '%s\n' "$current_crontab" | grep -v "${BS_MENU_AUTOUPDATE_MARKER}")"
    printf '%s\n' "$new_crontab" | crontab - || rc=1
    if (( rc == 0 )); then
      echo "   $(t autoupd.disabled)"
    else
      echo "   $(t autoupd.failed_off)" >&2
    fi
  else
    # лаунчер update_menu создаётся установщиком; на всякий случай проверим
    if [ ! -x /usr/local/bin/update_menu ]; then
      echo "   $(t autoupd.no_launcher)" >&2
    fi
    current_crontab="$(crontab -l 2>/dev/null)"
    new_crontab="$(printf '%s\n%s\n' "$current_crontab" \
      "${BS_MENU_AUTOUPDATE_SCHEDULE} ${BS_MENU_AUTOUPDATE_COMMAND} >> ${BS_MENU_AUTOUPDATE_LOG} 2>&1 # ${BS_MENU_AUTOUPDATE_MARKER}")"
    printf '%s\n' "$new_crontab" | sed '/^$/d' | crontab - || rc=1
    if (( rc == 0 )); then
      echo "   $(t autoupd.enabled "${BS_MENU_AUTOUPDATE_SCHEDULE}" "${BS_MENU_AUTOUPDATE_LOG}")"
    else
      echo "   $(t autoupd.failed_on)" >&2
    fi
  fi

  press_any_key_to_return_menu;
}

# Публикация push&pull на отдельном домене (nginx + сертификат)
# Переменные: push_domain, push_cert_path, push_key_path
action_settings_push_server(){
  local pb
  pb=$(realpath "$dir/${BS_PATH_ANSIBLE_PLAYBOOKS}/${BS_ANSIBLE_PB_SETTINGS_PUSH_SERVER}")

  run_menu_playbook "${pb}" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS \
  -e "push_domain=${push_domain} \
  push_cert_path=${push_cert_path:-} \
  push_key_path=${push_key_path:-} \
  push_pub_port=${BS_PUSH_SERVER_PUB_PORT} \
  push_sub_port=${BS_PUSH_SERVER_SUB_PORT} \
  service_nginx_name=${BS_SERVICE_NGINX_NAME} \
  path_nginx=${BS_PATH_NGINX} \
  path_nginx_sites_conf=${BS_PATH_NGINX_SITES_CONF} \
  path_nginx_sites_enabled=${BS_PATH_NGINX_SITES_ENABLED} \
  menu_lang=${BS_MENU_LANG_CURRENT:-ru}"

  press_any_key_to_return_menu;
}

# Настройка SMTP-аккаунта в общем /var/www/html/.msmtprc
# Переменные: account_name, smtp_host, smtp_port, email_from, is_auth,
# authentication_method, login, password, enable_TLS
action_settings_smtp_site(){
  local pb
  pb=$(realpath "$dir/${BS_PATH_ANSIBLE_PLAYBOOKS}/${BS_ANSIBLE_PB_SETTINGS_SMTP_SITES}")

  run_menu_playbook "${pb}" $BS_ANSIBLE_RUN_PLAYBOOKS_PARAMS \
  -e "is_actions_account=Y \
  site=${site:-${account_name}} \
  account_name=${account_name} \
  smtp_host=${smtp_host} \
  smtp_port=${smtp_port} \
  email_from=${email_from} \
  is_auth=${is_auth} \
  authentication_method=${authentication_method} \
  login=${login} \
  password=${password} \
  enable_TLS=${enable_TLS} \
  smtp_file_sites_config=${BS_SMTP_FILE_SITES_CONFIG} \
  smtp_file_user_config=${BS_SMTP_FILE_USER_CONFIG} \
  smtp_file_group_user_config=${BS_SMTP_FILE_GROUP_USER_CONFIG} \
  smtp_file_permissions_config=${BS_SMTP_FILE_PERMISSIONS_CONFIG} \
  smtp_file_user_log=${BS_SMTP_FILE_USER_LOG} \
  smtp_file_group_user_log=${BS_SMTP_FILE_GROUP_USER_LOG}"

  press_any_key_to_return_menu;
}
