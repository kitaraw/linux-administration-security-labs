#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../common" && pwd)/lab_guard.sh"
export DEBIAN_FRONTEND=noninteractive
debconf-set-selections <<'EOF'
postfix postfix/mailname string linux-lab.local
postfix postfix/main_mailer_type select Local only
EOF
apt-get update
apt-get install -y postfix logwatch cron mailutils libsasl2-modules ca-certificates tzdata
ln -snf /usr/share/zoneinfo/Europe/Moscow /etc/localtime
printf 'Europe/Moscow\n' > /etc/timezone
if [[ -f /etc/cron.daily/00logwatch ]]; then chmod -x /etc/cron.daily/00logwatch; fi
postconf -e 'inet_interfaces = loopback-only'
lab_start postfix
lab_start cron
# Do not install a job containing a placeholder address.
echo 'Packages ready. Run configure_smtp_relay.sh to configure mail and install cron.'
