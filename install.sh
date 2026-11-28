#!/usr/bin/env bash
set -Eeuo pipefail

DISTRO="${KALI_DISTRO:-kali-linux}"
ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

command -v wsl.exe >/dev/null || {
    echo 'wsl.exe is not available. Run this script from WSL or Windows.' >&2
    exit 1
}

if ! wsl.exe -d "$DISTRO" --user root -- true >/dev/null 2>&1; then
    echo "Installing $DISTRO. Windows may request administrator permission or a restart."
    wsl.exe --install --no-launch -d "$DISTRO"
fi

echo "Preparing $DISTRO as an isolated disposable lab distro..."
wsl.exe -d "$DISTRO" --user root -- bash -lc 'cat > /etc/wsl.conf <<"EOF"
[boot]
systemd=true
[user]
default=root
EOF
'
wsl.exe --terminate "$DISTRO" >/dev/null 2>&1 || true

wsl.exe -d "$DISTRO" --user root -- bash -lc \
    'export DEBIAN_FRONTEND=noninteractive; apt-get update; apt-get install -y cowsay sl iproute2 procps sudo apache2 postfix logwatch cron mailutils libsasl2-modules ca-certificates openssh-server openssh-client iptables'

echo
echo "Kali is ready. Enter it with:"
echo "  wsl.exe -d $DISTRO"
echo
echo "Then run from the mounted project directory:"
echo "  cd $ROOT_DIR"
echo "  ./get_all_info.sh"
