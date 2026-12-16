#!/usr/bin/env bash
# Minimal host packages. Safe to re-run; skips packages already installed.
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "$0")/../.." && pwd)/lib/common.sh"
load_config
need_root_or_sudo

PKGS=(curl ca-certificates gnupg lsb-release apt-transport-https software-properties-common unzip jq)

missing=()
for p in "${PKGS[@]}"; do
  if is_pkg_installed "$p"; then
    ok "$p already installed"
  else
    missing+=("$p")
  fi
done

if [[ ${#missing[@]} -eq 0 ]]; then
  skip "base packages already satisfied"
  exit 0
fi

log "apt update"
run_as_root apt-get update -y
log "install: ${missing[*]}"
run_as_root apt-get install -y "${missing[@]}"
ok "base packages installed"
