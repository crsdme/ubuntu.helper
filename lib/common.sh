#!/usr/bin/env bash
# Shared helpers for modules and bin/* scripts.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_JSON="${CONFIG_JSON:-$ROOT_DIR/config.json}"

HELPER_T0="${HELPER_T0:-$(date +%s)}"

elapsed_str() {
  local t0="${1:-$HELPER_T0}"
  local now sec
  now="$(date +%s)"
  sec=$((now - t0))
  if [[ "$sec" -lt 0 ]]; then sec=0; fi
  printf '%dm%02ds' $((sec / 60)) $((sec % 60))
}

log()  { printf '==> [%s] %s\n' "$(elapsed_str)" "$*"; }
ok()   { printf '    OK  [%s] %s\n' "$(elapsed_str)" "$*"; }
skip() { printf '    SKIP [%s] %s\n' "$(elapsed_str)" "$*"; }
warn() { printf '    WARN [%s] %s\n' "$(elapsed_str)" "$*" >&2; }
die()  { printf '    ERR  [%s] %s\n' "$(elapsed_str)" "$*" >&2; exit 1; }

need_root_or_sudo() {
  if [[ "${EUID}" -eq 0 ]]; then
    SUDO=""
  elif command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
  else
    die "Need root or sudo"
  fi
}

# Read string/number/array from config.json via python3
json_get() {
  local key="$1"
  local default="${2-}"
  if [[ ! -f "$CONFIG_JSON" ]]; then
    printf '%s' "$default"
    return 0
  fi
  python3 - "$CONFIG_JSON" "$key" "$default" <<'PY'
import json, sys
path, key, default = sys.argv[1], sys.argv[2], sys.argv[3]
try:
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
except Exception:
    print(default, end="")
    raise SystemExit(0)
cur = data
for part in key.split("."):
    if isinstance(cur, dict) and part in cur:
        cur = cur[part]
    else:
        print(default, end="")
        raise SystemExit(0)
if isinstance(cur, list):
    print(" ".join(str(x) for x in cur), end="")
elif cur is None:
    print(default, end="")
else:
    print(cur, end="")
PY
}

# ~/… or relative → under $HOME; absolute stays
resolve_user_path() {
  case "$1" in
    "~/"*) printf '%s\n' "${HOME}/${1:2}" ;;
    "~") printf '%s\n' "$HOME" ;;
    /*) printf '%s\n' "$1" ;;
    *) printf '%s\n' "${HOME}/${1}" ;;
  esac
}

load_config() {
  local preset_swap="${SWAP_SIZE_GB-}"
  local preset_ssh_users="${SSH_ALLOW_USERS-}"
  local preset_ssh_dropin="${APPLY_SSH_DROPIN-}"
  local preset_ssh_pw="${SSH_PASSWORD_AUTH-}"
  local preset_ssh_root="${SSH_PERMIT_ROOT-}"

  HOME_APPS_DIR="${HOME_APPS_DIR:-apps}"
  HOME_SERVICES_DIR="${HOME_SERVICES_DIR:-services}"
  APPS_PATH="${HOME}/${HOME_APPS_DIR}"
  SERVICES_PATH="${HOME}/${HOME_SERVICES_DIR}"
  # scripts = your tools; cron = scheduler that may call them
  SCRIPTS_DIR="${SCRIPTS_DIR:-$SERVICES_PATH/scripts}"
  CRON_DIR="${CRON_DIR:-$SERVICES_PATH/cron}"

  if [[ -f "$CONFIG_JSON" ]]; then
    local jswap jusers jcron jscripts
    jswap="$(json_get swap_gb "")"
    jusers="$(json_get ssh_allow_users "")"
    jcron="$(json_get cron_dir "")"
    jscripts="$(json_get scripts_dir "")"
    [[ -n "$jswap" ]] && SWAP_SIZE_GB="$jswap"
    [[ -n "$jusers" ]] && SSH_ALLOW_USERS="$jusers"
    [[ -n "$jcron" ]] && CRON_DIR="$jcron"
    [[ -n "$jscripts" ]] && SCRIPTS_DIR="$jscripts"
  fi

  CRON_DIR="$(resolve_user_path "$CRON_DIR")"
  SCRIPTS_DIR="$(resolve_user_path "$SCRIPTS_DIR")"

  SSH_PASSWORD_AUTH="${SSH_PASSWORD_AUTH:-no}"
  SSH_PERMIT_ROOT="${SSH_PERMIT_ROOT:-prohibit-password}"

  if [[ -n "${preset_swap}" ]]; then SWAP_SIZE_GB="$preset_swap"; fi
  if [[ -n "${preset_ssh_users}" ]]; then SSH_ALLOW_USERS="$preset_ssh_users"; fi
  if [[ -n "${preset_ssh_dropin}" ]]; then APPLY_SSH_DROPIN="$preset_ssh_dropin"; fi
  if [[ -n "${preset_ssh_pw}" ]]; then SSH_PASSWORD_AUTH="$preset_ssh_pw"; fi
  if [[ -n "${preset_ssh_root}" ]]; then SSH_PERMIT_ROOT="$preset_ssh_root"; fi

  SWAP_SIZE_GB="${SWAP_SIZE_GB:-2}"
}

module_enabled() {
  local key="$1"
  local val="${!key:-0}"
  [[ "$val" == "1" || "$val" == "true" || "$val" == "yes" ]]
}

have_cmd() {
  command -v "$1" >/dev/null 2>&1
}

is_pkg_installed() {
  dpkg -s "$1" >/dev/null 2>&1
}

run_as_root() {
  need_root_or_sudo
  # shellcheck disable=SC2086
  $SUDO "$@"
}
