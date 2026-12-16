#!/usr/bin/env bash
# ~/services/cron — drop scripts + jobs file; timer runs matching lines.
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "$0")/../.." && pwd)/lib/common.sh"
load_config
need_root_or_sudo

EX="$ROOT_DIR/examples/cron"
DST="${CRON_DIR:-$SERVICES_PATH/cron}"
mkdir -p "$DST/scripts" "$DST/log" "$DST/state"

if [[ ! -f "$DST/tick.sh" ]]; then
  cp -a "$EX/tick.sh" "$DST/tick.sh"
  ok "copied tick.sh"
else
  ok "keep $DST/tick.sh"
fi
chmod +x "$DST/tick.sh"

if [[ ! -f "$DST/jobs" ]]; then
  cp -a "$EX/jobs" "$DST/jobs"
  ok "copied jobs"
else
  ok "keep $DST/jobs"
fi

# example scripts (never overwrite)
for f in "$EX"/scripts/*; do
  [[ -f "$f" ]] || continue
  base="$(basename "$f")"
  if [[ ! -e "$DST/scripts/$base" ]]; then
    cp -a "$f" "$DST/scripts/$base"
    chmod +x "$DST/scripts/$base" 2>/dev/null || true
    ok "script $base"
  fi
done

UNIT_DIR="/etc/systemd/system"
run_as_root tee "$UNIT_DIR/helper-cron.service" >/dev/null <<EOF
[Unit]
Description=Helper cron tick
After=network.target

[Service]
Type=oneshot
User=${USER}
Environment=HOME=${HOME}
WorkingDirectory=${DST}
ExecStart=${DST}/tick.sh
Nice=10
EOF

run_as_root tee "$UNIT_DIR/helper-cron.timer" >/dev/null <<'EOF'
[Unit]
Description=Helper cron every minute

[Timer]
OnBootSec=1min
OnUnitActiveSec=1min
AccuracySec=15s
Persistent=true

[Install]
WantedBy=timers.target
EOF

run_as_root systemctl daemon-reload
run_as_root systemctl enable --now helper-cron.timer
ok "cron dir: $DST  (edit jobs + scripts/)"
warn "only scripts under $DST/scripts are run — see examples/cron"
