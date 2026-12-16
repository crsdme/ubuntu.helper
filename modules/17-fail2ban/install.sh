#!/usr/bin/env bash
# fail2ban with SSH jail (and optional Traefik/nginx if present later).
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "$0")/../.." && pwd)/lib/common.sh"
load_config
need_root_or_sudo

run_as_root apt-get update -y
run_as_root apt-get install -y fail2ban

JAIL="/etc/fail2ban/jail.local"
if [[ -f "$JAIL" ]]; then
  ok "keep existing $JAIL"
else
  run_as_root tee "$JAIL" >/dev/null <<'EOF'
[DEFAULT]
bantime  = 1h
findtime = 10m
maxretry = 5
backend  = systemd
ignoreip = 127.0.0.1/8 ::1

[sshd]
enabled = true
port    = ssh
filter  = sshd
EOF
  ok "wrote $JAIL (sshd jail)"
fi

run_as_root systemctl enable --now fail2ban
run_as_root systemctl restart fail2ban
ok "fail2ban active"
warn "status: sudo fail2ban-client status sshd"
