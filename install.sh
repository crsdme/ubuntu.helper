#!/usr/bin/env bash
# Install Helper WITHOUT git — curl/wget + tar.
set -euo pipefail

INSTALL_DIR="${HELPER_DIR:-$HOME/helper}"
HELPER_GITHUB="${HELPER_GITHUB:-crsdme/ubuntu.helper}"
HELPER_REF="${HELPER_REF:-master}"
HELPER_URL="${HELPER_URL:-}"
# Set HELPER_UPDATE=1 to re-download from GitHub even if /srv/helper already exists
HELPER_UPDATE="${HELPER_UPDATE:-0}"

log()  { printf '==> %s\n' "$*"; }
ok()   { printf '    OK  %s\n' "$*"; }
warn() { printf '    WARN %s\n' "$*" >&2; }
die()  { printf '    ERR  %s\n' "$*" >&2; exit 1; }

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "need '$1' (apt install it first)"
}

resolve_url() {
  if [[ -n "$HELPER_URL" ]]; then
    printf '%s\n' "$HELPER_URL"
    return
  fi
  if [[ -n "$HELPER_GITHUB" ]]; then
    printf 'https://github.com/%s/archive/refs/heads/%s.tar.gz\n' "$HELPER_GITHUB" "$HELPER_REF"
    return
  fi
  printf '\n'
}

self_dir=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
  self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

find_helper() {
  local root="$1"
  [[ -f "$root/helper" && -d "$root/modules" && -d "$root/lib" ]]
}

chmod_tree() {
  local root="$1"
  chmod +x "$root/helper" "$root/install.sh" 2>/dev/null || true
  chmod +x "$root"/bin/* 2>/dev/null || true
  chmod +x "$root"/modules/*/install.sh 2>/dev/null || true
  chmod +x "$root"/examples/cron/tick.sh 2>/dev/null || true
  chmod +x "$root"/examples/scripts/* 2>/dev/null || true
  chmod +x "$root"/modules/34-scripts/install.sh 2>/dev/null || true
  chmod +x "$root"/pipelines/health/*.sh 2>/dev/null || true
}

download_and_extract() {
  local url="$1"
  need_cmd curl
  need_cmd tar

  local tmp
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" RETURN

  local archive="$tmp/helper.archive"
  log "download $url"
  curl -fsSL "$url" -o "$archive"

  local extract="$tmp/extract"
  mkdir -p "$extract"
  case "$url" in
    *.zip) need_cmd unzip; unzip -q "$archive" -d "$extract" ;;
    *) tar -xzf "$archive" -C "$extract" ;;
  esac

  local src
  src="$(find "$extract" -mindepth 1 -maxdepth 1 -type d | head -1)"
  [[ -n "$src" ]] || die "empty archive"
  find_helper "$src" || die "archive has no helper/modules"

  mkdir -p "$(dirname "$INSTALL_DIR")" "$INSTALL_DIR"
  local keep_cfg="$tmp/keep-config.json"
  [[ -f "$INSTALL_DIR/config.json" ]] && cp "$INSTALL_DIR/config.json" "$keep_cfg" || true
  log "install/refresh $INSTALL_DIR"
  cp -a "$src"/. "$INSTALL_DIR"/
  if [[ -f "$keep_cfg" ]]; then
    cp "$keep_cfg" "$INSTALL_DIR/config.json"
    ok "kept config.json"
  fi
}

ROOT=""
url="$(resolve_url)"

# After overwriting INSTALL_DIR, re-exec so bash does not keep reading a replaced script
# (that produces nonsense like: d_tree: command not found).
reexec_installed() {
  log "re-exec $INSTALL_DIR/install.sh $*"
  exec env HELPER_UPDATE=0 HELPER_DIR="$INSTALL_DIR" HELPER_REF="$HELPER_REF" \
    HELPER_GITHUB="$HELPER_GITHUB" HELPER_URL="$HELPER_URL" \
    bash "$INSTALL_DIR/install.sh" "$@"
}

if [[ "$HELPER_UPDATE" == "1" || "$HELPER_UPDATE" == "true" || "$HELPER_UPDATE" == "yes" ]]; then
  [[ -n "$url" ]] || die "HELPER_UPDATE=1 needs HELPER_GITHUB or HELPER_URL"
  log "HELPER_UPDATE=1 — refresh from remote"
  download_and_extract "$url"
  reexec_installed "$@"
elif [[ -n "$self_dir" ]] && find_helper "$self_dir"; then
  ROOT="$self_dir"
  log "using local tree: $ROOT (set HELPER_UPDATE=1 to pull from GitHub)"
elif find_helper "$INSTALL_DIR"; then
  ROOT="$INSTALL_DIR"
  log "using existing: $ROOT (set HELPER_UPDATE=1 to pull from GitHub)"
else
  if [[ -z "$url" ]]; then
    cat >&2 <<'EOF'
No local helper tree and no download URL.

  HELPER_GITHUB=crsdme/ubuntu.helper
  HELPER_URL=https://github.com/crsdme/ubuntu.helper/archive/refs/heads/master.tar.gz
  HELPER_DIR=~/helper

Example:
  curl -fsSL https://raw.githubusercontent.com/crsdme/ubuntu.helper/master/install.sh | bash -s -- path

Update existing install:
  HELPER_UPDATE=1 HELPER_REF=master HELPER_DIR=/srv/helper bash /srv/helper/install.sh path
EOF
    exit 1
  fi
  download_and_extract "$url"
  # Piped first install also re-execs from disk (clean PATH step)
  reexec_installed "$@"
fi

chmod_tree "$ROOT"
ok "ready at $ROOT"

if [[ $# -eq 0 ]]; then
  set -- path
  warn "no args — running: helper path"
fi

log "helper $*"
cd "$ROOT"
exec bash "$ROOT/helper" "$@"
