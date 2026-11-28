#!/usr/bin/env bash
set -Eeuo pipefail
[[ $EUID -eq 0 ]] || { echo 'Run this script as root in Kali WSL.' >&2; exit 1; }
. /etc/os-release
[[ ${ID:-} == kali ]] || { echo 'Run this script only in Kali Linux.' >&2; exit 1; }


[[ $EUID -eq 0 ]] || {
    echo "Скрипт необходимо запускать от root." >&2
    exit 1
}

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y cowsay sl iproute2 procps dpkg

{
    echo "===== DISTRIBUTION ====="
    cat /etc/os-release
    echo
    echo "===== KERNEL ====="
    uname -a
    echo
    echo "===== INSTALLED PACKAGES ====="
    dpkg-query -W -f='${binary:Package}\t${Version}\t${db:Status-Status}\n' \
        | awk '$3 == "installed" { print }'
    echo
    echo "===== RUNNING PROCESSES ====="
    ps auxww
    echo
    echo "===== OPEN PORTS ====="
    ss -tulpn
} > "$SCRIPT_DIR/info"

tar -cf "$SCRIPT_DIR/OS_RESULT.tar" -C "$SCRIPT_DIR" info

echo "Создан архив $SCRIPT_DIR/OS_RESULT.tar"
tar -tf "$SCRIPT_DIR/OS_RESULT.tar"
