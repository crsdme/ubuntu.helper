#!/usr/bin/env bash
# Ensure `docker compose` plugin is available.
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "$0")/../.." && pwd)/lib/common.sh"
load_config

if ! have_cmd docker; then
  warn "docker missing — enable MODULE_DOCKER or: bin/apply docker"
  exit 0
fi

if docker compose version >/dev/null 2>&1; then
  skip "docker compose already present ($(docker compose version --short 2>/dev/null || echo ok))"
  exit 0
fi

need_root_or_sudo
run_as_root apt-get update -y
run_as_root apt-get install -y docker-compose-plugin
ok "docker compose plugin installed"
