#!/bin/bash

# При подключении из файлов Bash запускаем меню один раз на интерактивный SSH-вход.
if [[ "${BASH_SOURCE[0]}" != "$0" ]]; then
    if [[ $- == *i* && -n ${SSH_CONNECTION:-} && -t 0 && -t 1 &&
          -z ${BS_MENU_SSH_STARTED:-} && -x /root/menu.sh ]]; then
        export BS_MENU_SSH_STARTED=1
        /root/menu.sh || :
    fi
    return 0
fi

set -eu
umask 077
login_file=/root/.profile
for file in /root/.bash_profile /root/.bash_login; do
    if [[ -r "$file" ]]; then
        login_file="$file"
        break
    fi
done

hook='[ -z "${BASH_VERSION:-}" ] || [ ! -r /root/vm_menu/bash_scripts/ssh_autostart.sh ] || . /root/vm_menu/bash_scripts/ssh_autostart.sh'
legacy=$'\nif [ -n "$SSH_CONNECTION" ]; then\n  /root/vm_menu/menu.sh\nfi\n'
backup_dir=""
temp_file=""
trap '[[ -z "$temp_file" ]] || rm -f -- "$temp_file"' EXIT

function update_startup_file() {
    local file="$1" install_hook="$2" content="" original="" backup
    if [[ -e "$file" || -L "$file" ]]; then
        file="$(readlink -f -- "$file")"
        [[ -f "$file" ]]
        original="$(cat -- "$file" && printf .)"
        original="${original%.}"
    fi
    content="${original//"$legacy"/$'\n'}"
    if [[ "$install_hook" == yes && "$content" != *"$hook"* ]]; then
        content+=$'\n'"$hook"$'\n'
    fi
    if [[ "$original" == "$content" ]]; then
        return 0
    fi

    temp_file="$(mktemp "${file}.bitrixvm.XXXXXX")"
    if [[ -f "$file" ]]; then
        if [[ -z "$backup_dir" ]]; then
            mkdir -p /root/backup_vm_menu
            backup_dir="$(mktemp -d /root/backup_vm_menu/ssh-startup.XXXXXX)"
            printf 'Резервная копия файлов автозапуска: %s\n' "$backup_dir"
        fi
        backup="$(mktemp "$backup_dir/${file##*/}.XXXXXX")"
        cp -p -- "$file" "$backup"
        cmp -s -- "$file" "$backup"
        cp -p -- "$file" "$temp_file"
    fi
    printf '%s' "$content" > "$temp_file"
    bash -n "$temp_file"
    mv -fT -- "$temp_file" "$file"
    temp_file=""
}

update_startup_file /root/.bashrc yes
update_startup_file "$login_file" yes
if [[ "$login_file" != /root/.profile && -f /root/.profile ]]; then
    update_startup_file /root/.profile no
fi
