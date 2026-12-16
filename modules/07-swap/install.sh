#!/usr/bin/env bash
# Create swapfile (if none) + light sysctl / nofile limits.
# SWAP_SIZE_GB from env (default: 2, or helper -swap=4).
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "$0")/../.." && pwd)/lib/common.sh"
load_config
need_root_or_sudo

SWAP_SIZE_GB="${SWAP_SIZE_GB:-2}"
SWAPFILE="${SWAPFILE:-/swapfile}"
SWAPPINESS="${SWAPPINESS:-10}"

# --- swap ---
if swapon --show | grep -q .; then
  skip "swap already active:"
  swapon --show || true
else
  if [[ -f "$SWAPFILE" ]]; then
    log "enable existing $SWAPFILE"
  else
    log "create ${SWAP_SIZE_GB}G swap at $SWAPFILE"
    run_as_root fallocate -l "${SWAP_SIZE_GB}G" "$SWAPFILE" \
      || run_as_root dd if=/dev/zero of="$SWAPFILE" bs=1M count=$((SWAP_SIZE_GB * 1024)) status=progress
    run_as_root chmod 600 "$SWAPFILE"
    run_as_root mkswap "$SWAPFILE"
  fi
  run_as_root swapon "$SWAPFILE"
  if ! grep -qF "$SWAPFILE" /etc/fstab; then
    echo "$SWAPFILE none swap sw 0 0" | run_as_root tee -a /etc/fstab >/dev/null
    ok "fstab entry added"
  fi
  ok "swap on (${SWAP_SIZE_GB}G)"
fi

# --- sysctl ---
SYSCTL_FILE="/etc/sysctl.d/99-helper.conf"
run_as_root tee "$SYSCTL_FILE" >/dev/null <<EOF
# written by Helper -swap
vm.swappiness=${SWAPPINESS}
vm.vfs_cache_pressure=50
fs.inotify.max_user_watches=524288
EOF
run_as_root sysctl --system >/dev/null
ok "sysctl: swappiness=${SWAPPINESS}, vfs_cache_pressure=50, inotify watches"

# --- nofile limits (shell + common services) ---
LIMITS_FILE="/etc/security/limits.d/99-helper.conf"
run_as_root tee "$LIMITS_FILE" >/dev/null <<'EOF'
* soft nofile 65535
* hard nofile 65535
root soft nofile 65535
root hard nofile 65535
EOF
ok "limits: nofile 65535 ($LIMITS_FILE)"
warn "nofile for current session applies after re-login"
