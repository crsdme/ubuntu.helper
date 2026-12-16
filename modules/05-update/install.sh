#!/usr/bin/env bash
# One-shot apt update + upgrade (safe packages). Idempotent enough to re-run.
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "$0")/../.." && pwd)/lib/common.sh"
load_config
need_root_or_sudo

log "apt update"
run_as_root apt-get update -y

log "apt upgrade"
DEBIAN_FRONTEND=noninteractive run_as_root apt-get upgrade -y

log "apt autoremove / autoclean"
DEBIAN_FRONTEND=noninteractive run_as_root apt-get autoremove -y
run_as_root apt-get autoclean -y

ok "system packages updated"
