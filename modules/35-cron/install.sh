#!/usr/bin/env bash
# cron_dir — jobs + timer. Scripts come from scripts module / scripts_dir.
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "$0")/../.." && pwd)/lib/common.sh"
load_config
need_root_or_sudo

EX="$ROOT_DIR/examples/cron"
DST="${CRON_DIR}"
SCRIPTS="${SCRIPTS_DIR}"
mkdir -p "$DST/log" "$DST/state" "$SCRIPTS"

# always refresh tick (wiring to SCRIPTS_DIR)
cp -a "$EX/tick.sh" "$DST/tick.sh"
chmod +x "$DST/tick.sh"
ok "tick.sh → $DST"

if [[ ! -f "$DST/jobs" ]]; then
  cp -a "$EX/jobs" "$DST/jobs"
  ok "jobs → $DST (edit to schedule)"
else
  ok "keep $DST/jobs"
fi

# migrate leftovers from old cron_dir/scripts/
if [[ -d "$DST/scripts" ]]; then
  for f in "$DST/scripts"/*; do
    [[ -f "$f" ]] || continue
    base="$(basename "$f")"
    if [[ ! -e "$SCRIPTS/$base" ]]; then
      cp -a "$f" "$SCRIPTS/$base"
      chmod +x "$SCRIPTS/$base" 2>/dev/null || true
      ok "migrated $base → $SCRIPTS"
    fi
  done
fi

UNIT_DIR="/etc/systemd/system"
run_as_root tee "$UNIT_DIR/helper-cron.service" >/dev/null <<EOF
[Unit]
Description=Helper cron tick
After=network.target

[Service]
Type=oneshot
User=${USER}
Environment=HOME=${HOME}
Environment=SCRIPTS_DIR=${SCRIPTS}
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
ok "cron_dir: $DST  (jobs + timer)"
ok "scripts:  $SCRIPTS  (helper run) — seeded by: helper scripts"
warn "schedule names in jobs must exist under scripts_dir"
