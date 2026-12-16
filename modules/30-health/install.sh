#!/usr/bin/env bash
# Disk/RAM/docker check every 15 min → ~/services/health/status.txt
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "$0")/../.." && pwd)/lib/common.sh"
load_config
need_root_or_sudo

SRC="$ROOT_DIR/pipelines/health"
DST="$SERVICES_PATH/health"
mkdir -p "$DST"

for f in healthcheck.sh health.env.example; do
  if [[ -e "$DST/$f" ]]; then
    ok "keep existing $DST/$f"
  else
    cp -a "$SRC/$f" "$DST/$f"
    ok "copied $f"
  fi
done
chmod +x "$DST/healthcheck.sh"
[[ -f "$DST/health.env" ]] || cp "$DST/health.env.example" "$DST/health.env"

UNIT_DIR="/etc/systemd/system"
run_as_root tee "$UNIT_DIR/helper-health.service" >/dev/null <<EOF
[Unit]
Description=Helper healthcheck
After=network.target

[Service]
Type=oneshot
User=${USER}
Environment=HOME=${HOME}
ExecStart=${DST}/healthcheck.sh
Nice=10
EOF

run_as_root tee "$UNIT_DIR/helper-health.timer" >/dev/null <<'EOF'
[Unit]
Description=Helper healthcheck every 15 minutes

[Timer]
OnBootSec=2min
OnUnitActiveSec=15min
Persistent=true

[Install]
WantedBy=timers.target
EOF

run_as_root systemctl daemon-reload
run_as_root systemctl enable --now helper-health.timer
bash "$DST/healthcheck.sh" || warn "see $DST/status.txt"
ok "health → $DST/status.txt"
