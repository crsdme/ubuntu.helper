#!/usr/bin/env bash
# cron_dir — jobs + timer. Scripts live in scripts_dir (helper run).
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "$0")/../.." && pwd)/lib/common.sh"
load_config
need_root_or_sudo

EX="$ROOT_DIR/examples/cron"
EX_SCRIPTS="$ROOT_DIR/examples/scripts"
DST="${CRON_DIR}"
SCRIPTS="${SCRIPTS_DIR}"
mkdir -p "$DST/log" "$DST/state" "$SCRIPTS"

if [[ ! -f "$DST/tick.sh" ]]; then
  cp -a "$EX/tick.sh" "$DST/tick.sh"
  ok "copied tick.sh"
else
  # refresh tick so SCRIPTS_DIR wiring stays current
  cp -a "$EX/tick.sh" "$DST/tick.sh"
  ok "refreshed tick.sh"
fi
chmod +x "$DST/tick.sh"

if [[ ! -f "$DST/jobs" ]]; then
  cp -a "$EX/jobs" "$DST/jobs"
  ok "copied jobs"
else
  ok "keep $DST/jobs"
fi

# example scripts into scripts_dir (never overwrite)
for f in "$EX_SCRIPTS"/*; do
  [[ -f "$f" ]] || continue
  base="$(basename "$f")"
  if [[ ! -e "$SCRIPTS/$base" ]]; then
    cp -a "$f" "$SCRIPTS/$base"
    chmod +x "$SCRIPTS/$base" 2>/dev/null || true
    ok "script $base → $SCRIPTS"
  fi
done

# one-time migrate from old cron_dir/scripts/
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
ok "scripts: $SCRIPTS  (helper run NAME)"
ok "cron:    $DST  (edit jobs — optional schedule)"
warn "cron only schedules; scripts are independent"
