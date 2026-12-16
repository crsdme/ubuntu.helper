#!/usr/bin/env bash
# Key-only SSH. Call via: helper -ssh  (after pubkey works)
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "$0")/../.." && pwd)/lib/common.sh"
load_config

SSH_PASSWORD_AUTH="${SSH_PASSWORD_AUTH:-no}"
SSH_PERMIT_ROOT="${SSH_PERMIT_ROOT:-prohibit-password}"
SSH_ALLOW_USERS="${SSH_ALLOW_USERS:-${USER:-}}"

need_root_or_sudo
DROP_DIR="/etc/ssh/sshd_config.d"
DROP_FILE="$DROP_DIR/99-helper-ssh.conf"
run_as_root mkdir -p "$DROP_DIR"

if [[ -f "$DROP_FILE" ]]; then
  skip "already exists: $DROP_FILE (delete to regenerate)"
  exit 0
fi

{
  echo "PasswordAuthentication ${SSH_PASSWORD_AUTH}"
  echo "KbdInteractiveAuthentication no"
  echo "PermitRootLogin ${SSH_PERMIT_ROOT}"
  echo "PubkeyAuthentication yes"
  echo "X11Forwarding no"
  if [[ -n "$SSH_ALLOW_USERS" ]]; then
    echo "AllowUsers ${SSH_ALLOW_USERS}"
  fi
} | run_as_root tee "$DROP_FILE" >/dev/null

ok "wrote $DROP_FILE (AllowUsers=${SSH_ALLOW_USERS})"
warn "keep this session open"
warn "then: sudo sshd -t && sudo systemctl reload ssh"
warn "new session must work before you close this one"
