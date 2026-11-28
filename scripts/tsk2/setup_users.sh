#!/usr/bin/env bash
set -Eeuo pipefail
[[ $EUID -eq 0 ]] || { echo 'Run this script as root in Kali WSL.' >&2; exit 1; }
. /etc/os-release
[[ ${ID:-} == kali ]] || { echo 'Run this script only in Kali Linux.' >&2; exit 1; }
[[ $EUID -eq 0 ]] || {
    echo "Скрипт необходимо запускать от root." >&2
    exit 1
}
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y sudo apache2

ensure_group() {
    getent group "$1" >/dev/null || groupadd "$1"
}

ensure_user() {
    local user_name="$1"
    local primary_group="$2"
    if ! id "$user_name" >/dev/null 2>&1; then
        useradd -m -s /bin/bash -g "$primary_group" "$user_name"
    else
        usermod -s /bin/bash -g "$primary_group" "$user_name"
    fi
    usermod -aG "$primary_group" "$user_name"
}

ensure_group default_users
ensure_group secret_users

ensure_user user default_users
ensure_user secret_agent secret_users
ensure_user secret_spy secret_users
ensure_user secret_boss secret_users

# Домашние каталоги доступны владельцу и группе secret_users,
# но закрыты для остальных пользователей.
for user_name in secret_agent secret_spy secret_boss; do
    chown "$user_name:secret_users" "/home/$user_name"
    chmod 2750 "/home/$user_name"
done

# Требование задания: каталог /var доступен любому пользователю и группе.
chmod 777 /var

install -m 0440 /dev/null /etc/sudoers.d/default_users
printf '%s\n' '%default_users ALL=(ALL:ALL) NOPASSWD: ALL' \
    > /etc/sudoers.d/default_users
visudo -cf /etc/sudoers.d/default_users

# Стандартный порт Apache — 80. В WSL он иногда занят Windows или другим
# локальным сервисом; тогда выбираем запасной свободный порт внутри Kali.
# Остановка Apache нужна для повторного запуска скрипта: его текущий порт
# не должен ошибочно считаться занятым чужим процессом.
service apache2 stop >/dev/null 2>&1 || true
apache_port=''
for candidate in 80 8080 8082 8083 8084 8085 8090; do
    if ! ss -ltnH "sport = :$candidate" | grep -q .; then
        apache_port="$candidate"
        break
    fi
done
[[ -n "$apache_port" ]] || {
    echo 'Не найден свободный порт для Apache (проверялись 80, 8080, 8082-8085, 8090).' >&2
    exit 1
}

sed -Ei "s/^[[:space:]]*Listen[[:space:]]+[0-9]+$/Listen $apache_port/" /etc/apache2/ports.conf
sed -Ei "s#<VirtualHost \*:[0-9]+>#<VirtualHost *:$apache_port>#" /etc/apache2/sites-available/000-default.conf
apache2ctl configtest
service apache2 restart
service apache2 status

echo "Задание 2 выполнено. Apache доступен в Kali на порту $apache_port."
