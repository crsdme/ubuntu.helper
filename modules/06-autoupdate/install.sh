#!/usr/bin/env bash
# Enable unattended-upgrades (security updates by default).
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "$0")/../.." && pwd)/lib/common.sh"
load_config
need_root_or_sudo

run_as_root apt-get update -y
run_as_root apt-get install -y unattended-upgrades apt-listchanges

# Enable the service via dpkg config (noninteractive)
echo 'unattended-upgrades unattended-upgrades/enable_auto_updates boolean true' \
  | run_as_root debconf-set-selections
DEBIAN_FRONTEND=noninteractive run_as_root dpkg-reconfigure -f noninteractive unattended-upgrades

# Keep it to security origin only (Ubuntu default-ish); ensure AutoUpdate on
AUTO_FILE="/etc/apt/apt.conf.d/20auto-upgrades"
run_as_root tee "$AUTO_FILE" >/dev/null <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::Download-Upgradeable-Packages "1";
APT::Periodic::AutocleanInterval "7";
EOF

ok "unattended-upgrades enabled (daily security updates, apt autoclean every 7d)"
warn "reboot may still be needed after kernel upgrades — check: cat /var/run/reboot-required 2>/dev/null"
