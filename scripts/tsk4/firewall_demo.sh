#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../common" && pwd)/lab_guard.sh"
DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
hold=${LAB_FIREWALL_HOLD_SECONDS:-10}
[[ $hold =~ ^[0-9]+$ ]] && (( hold <= 60 )) || { echo 'Hold must be 0..60 seconds' >&2; exit 1; }
tag="lab22-$(cat /proc/sys/kernel/random/uuid)"
rule=(! -i lo -p tcp --dport 80 -m comment --comment "$tag" -j REJECT)
# Independent watchdog survives terminal termination; no persistent firewall file.
rollback="/run/$tag.sh"
{
 printf '#!/bin/bash\n'
 for tool in iptables ip6tables; do
   printf '%q -w -D INPUT ' "$(command -v "$tool")"
   printf '%q ' "${rule[@]}"
   printf '2>/dev/null || true\n'
 done
} > "$rollback"
chmod 700 "$rollback"
cleanup() {
 bash "$rollback"
 kill "$watchdog" 2>/dev/null || true
 rm -f "$rollback"
 iptables -S INPUT > "$DIR/iptables_after.txt"
 ip6tables -S INPUT > "$DIR/ip6tables_after.txt"
 diff -u "$DIR/iptables_before.txt" "$DIR/iptables_after.txt"
 diff -u "$DIR/ip6tables_before.txt" "$DIR/ip6tables_after.txt"
}
iptables -S INPUT > "$DIR/iptables_before.txt"
ip6tables -S INPUT > "$DIR/ip6tables_before.txt"
(sleep 120; bash "$rollback") &
watchdog=$!
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
iptables -w -I INPUT 1 "${rule[@]}"
ip6tables -w -I INPUT 1 "${rule[@]}"
iptables -L INPUT -n -v --line-numbers > "$DIR/iptables.txt"
ip6tables -L INPUT -n -v --line-numbers > "$DIR/ip6tables.txt"
echo 'Rules active temporarily. Test port 80 from a second client now.'
sleep "$hold"
iptables -L INPUT -n -v --line-numbers > "$DIR/iptables.txt"
ip6tables -L INPUT -n -v --line-numbers > "$DIR/ip6tables.txt"
