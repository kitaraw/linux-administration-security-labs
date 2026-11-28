#!/usr/bin/env bash
[[ $EUID -eq 0 ]] || { echo 'Run this script as root in Kali WSL.' >&2; exit 1; }
. /etc/os-release
[[ ${ID:-} == kali ]] || { echo 'Run this script only in Kali Linux.' >&2; exit 1; }
lab_start() {
  systemctl start "$1"
  systemctl --no-pager --full status "$1"
}
lab_restart() {
  systemctl restart "$1"
}
