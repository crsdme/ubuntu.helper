#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "$0")/../.." && pwd)/lib/common.sh"
load_config

if have_cmd git; then
  skip "git already present ($(git --version))"
  exit 0
fi

need_root_or_sudo
run_as_root apt-get update -y
run_as_root apt-get install -y git
ok "git installed"
