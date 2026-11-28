#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../common" && pwd)/lab_guard.sh"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
case "${1:-gmail}" in
 gmail) host=smtp.gmail.com;; yandex) host=smtp.yandex.ru;; mailru) host=smtp.mail.ru;;
 *) echo 'Choose gmail, yandex or mailru' >&2; exit 1;;
esac
read -r -p 'Report recipient (your mailbox): ' recipient
read -r -p 'SMTP login / sender email: ' sender
for address in "$recipient" "$sender"; do
 [[ $address =~ ^[a-zA-Z0-9._+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$ ]] || { echo 'Invalid email' >&2; exit 1; }
done
read -r -s -p 'SMTP app password: ' password
printf '\n'
[[ -n $password && $password != *$'\n'* && $password != *$'\r'* ]] || exit 1
umask 077
postconf -e "relayhost = [$host]:587"
postconf -e 'inet_interfaces = loopback-only'
postconf -e 'smtp_sasl_auth_enable = yes'
maptype=''
for candidate in cdb lmdb hash; do
 if postconf -m | grep -qx "$candidate"; then maptype=$candidate; break; fi
done
[[ -n $maptype ]] || { echo 'No supported map type' >&2; exit 1; }
postconf -e "smtp_sasl_password_maps = $maptype:/etc/postfix/sasl_passwd"
postconf -e 'default_transport = smtp'
postconf -e 'relay_transport = relay'
postconf -e 'smtp_sasl_security_options = noanonymous'
postconf -e 'smtp_tls_security_level = verify'
postconf -e 'smtp_tls_CAfile = /etc/ssl/certs/ca-certificates.crt'
printf '[%s]:587 %s:%s\n' "$host" "$sender" "$password" > /etc/postfix/sasl_passwd
postmap "$maptype:/etc/postfix/sasl_passwd"
chmod 600 /etc/postfix/sasl_passwd*
unset password
printf 'MailFrom = %s\nmailer = "/usr/sbin/sendmail -t -f %s"\n' "$sender" "$sender" > /etc/logwatch/conf/logwatch.conf
# /etc/cron.d needs the username after the five time fields.
printf '0 0 * * * root /usr/sbin/logwatch --detail High --range yesterday --output mail --format text --mailto %s\n' "$recipient" > "$SCRIPT_DIR/cron.txt"
install -m 0644 "$SCRIPT_DIR/cron.txt" /etc/cron.d/logwatch-report
# Prevent a second report from the package's daily cron job (VM only).
if [[ -f /etc/cron.daily/00logwatch ]]; then chmod -x /etc/cron.daily/00logwatch; fi
postfix check
lab_restart postfix
lab_start cron
cp /etc/postfix/main.cf "$SCRIPT_DIR/main.cf"
echo 'Configured. Delivery must be checked in your mailbox; no test message was sent.'
