#!/usr/bin/env bash
# Install Docker Engine from Docker's official apt repo (Ubuntu).
# Skips entirely if `docker` is already on PATH.
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "$0")/../.." && pwd)/lib/common.sh"
load_config

if have_cmd docker; then
  skip "docker already present ($(docker --version 2>/dev/null | head -1))"
  exit 0
fi

need_root_or_sudo

# Prefer official Docker CE if we can add the repo; fall back to ubuntu docker.io
. /etc/os-release
ARCH="$(dpkg --print-architecture)"
KEYRING="/etc/apt/keyrings/docker.gpg"
LIST="/etc/apt/sources.list.d/docker.list"

run_as_root apt-get update -y
run_as_root apt-get install -y ca-certificates curl

run_as_root install -m 0755 -d /etc/apt/keyrings
if [[ ! -f "$KEYRING" ]]; then
  curl -fsSL "https://download.docker.com/linux/ubuntu/gpg" \
    | run_as_root gpg --dearmor -o "$KEYRING"
  run_as_root chmod a+r "$KEYRING"
  ok "docker apt key installed"
else
  ok "docker apt key already present"
fi

if [[ ! -f "$LIST" ]]; then
  echo "deb [arch=${ARCH} signed-by=${KEYRING}] https://download.docker.com/linux/ubuntu ${VERSION_CODENAME} stable" \
    | run_as_root tee "$LIST" >/dev/null
  ok "docker apt repo added"
else
  ok "docker apt repo already present"
fi

run_as_root apt-get update -y
run_as_root apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin

# Allow current user to use docker without root (ignored if root / no login user)
if [[ "${EUID}" -ne 0 && -n "${USER:-}" ]]; then
  run_as_root usermod -aG docker "$USER" || true
  warn "Log out/in (or newgrp docker) for group membership"
fi

ok "docker installed"
