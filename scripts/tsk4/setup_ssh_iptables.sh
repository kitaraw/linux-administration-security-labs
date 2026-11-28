#!/usr/bin/env bash
set -Eeuo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../common" && pwd)/lab_guard.sh"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
export DEBIAN_FRONTEND=noninteractive
id secret_agent >/dev/null
apt-get update
apt-get install -y openssh-server openssh-client iptables
install -d -m 0700 /root/.ssh
[[ -f /root/.ssh/lab_ed25519 ]] || ssh-keygen -q -t ed25519 -N '' -f /root/.ssh/lab_ed25519
install -d -o secret_agent -g secret_users -m 0700 /home/secret_agent/.ssh
install -o secret_agent -g secret_users -m 0600 /root/.ssh/lab_ed25519.pub /home/secret_agent/.ssh/authorized_keys
# Standalone config avoids first-value-wins and Include/Match surprises.
# Original configuration is restored by reverting the VM snapshot.
cat > /etc/ssh/sshd_config <<'EOF'
Port 22
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitEmptyPasswords no
PermitRootLogin no
UsePAM yes
AuthorizedKeysFile .ssh/authorized_keys
AllowUsers secret_agent
Subsystem sftp internal-sftp
EOF
install -d -m 0755 /run/sshd
/usr/sbin/sshd -t
lab_start ssh
lab_restart ssh
/usr/sbin/sshd -T > "$SCRIPT_DIR/sshd_effective.txt"
ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new -i /root/.ssh/lab_ed25519 secret_agent@127.0.0.1 id > "$SCRIPT_DIR/ssh_test.txt"
cp /etc/ssh/sshd_config "$SCRIPT_DIR/sshd_config"
cp /home/secret_agent/.ssh/authorized_keys "$SCRIPT_DIR/authorized_keys"
bash "$SCRIPT_DIR/firewall_demo.sh"
