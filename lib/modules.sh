#!/usr/bin/env bash
# Module registry + runner. Sourced after lib/common.sh.

declare -A MODULE_DIR=(
  [base]="modules/00-base"
  [update]="modules/05-update"
  [autoupdate]="modules/06-autoupdate"
  [swap]="modules/07-swap"
  [git]="modules/10-git"
  [ssh]="modules/15-ssh"
  [fail2ban]="modules/17-fail2ban"
  [docker]="modules/20-docker"
  [compose]="modules/21-compose"
  [health]="modules/30-health"
  [scripts]="modules/34-scripts"
  [cron]="modules/35-cron"
)

declare -A MODULE_KEY=(
  [base]="MODULE_BASE"
  [update]="MODULE_UPDATE"
  [autoupdate]="MODULE_AUTOUPDATE"
  [swap]="MODULE_SWAP"
  [git]="MODULE_GIT"
  [ssh]="MODULE_SSH"
  [fail2ban]="MODULE_FAIL2BAN"
  [docker]="MODULE_DOCKER"
  [compose]="MODULE_COMPOSE_PLUGIN"
  [health]="MODULE_HEALTH"
  [scripts]="MODULE_SCRIPTS"
  [cron]="MODULE_CRON"
)

declare -A MODULE_NEEDS=(
  [compose]="docker"
  [cron]=""
  [scripts]=""
  [health]=""
)

# swap сразу после base — до apt/docker, чтобы маленький VPS не умирал без памяти
MODULE_ORDER=(
  base swap update git ssh fail2ban
  docker compose health scripts cron autoupdate
)

run_module() {
  local name="$1"
  local force="${2:-0}"
  local step="${3:-}"
  local total="${4:-}"
  local dir="${MODULE_DIR[$name]:-}"
  local key="${MODULE_KEY[$name]:-}"

  [[ -n "$dir" ]] || die "Unknown module: $name (try: ${MODULE_ORDER[*]})"

  if [[ "$force" != "1" ]] && ! module_enabled "$key"; then
    skip "$name (disabled)"
    return 0
  fi

  local needs="${MODULE_NEEDS[$name]:-}"
  for dep in $needs; do
    case "$dep" in
      docker)
        have_cmd docker || { warn "$name needs docker — add -docker or install first"; return 0; }
        ;;
      compose)
        docker compose version >/dev/null 2>&1 || { warn "$name needs docker compose — add -compose"; return 0; }
        ;;
    esac
  done

  local install="$ROOT_DIR/$dir/install.sh"
  [[ -f "$install" ]] || die "Missing $install"

  local t_mod
  t_mod="$(date +%s)"
  if [[ -n "$step" && -n "$total" ]]; then
    log "step $step/$total — module $name"
  else
    log "module $name"
  fi

  bash "$install"
  ok "module $name finished (took $(elapsed_str "$t_mod"), total $(elapsed_str))"
}

run_modules_ordered() {
  local force="${1:-1}"
  shift
  local -A want=()
  local n
  local -a planned=()

  for n in "$@"; do
    want["$n"]=1
  done
  for n in "${MODULE_ORDER[@]}"; do
    [[ "${want[$n]:-}" == "1" ]] || continue
    planned+=("$n")
  done

  local total="${#planned[@]}"
  local i=0
  log "running $total module(s): ${planned[*]}"
  for n in "${planned[@]}"; do
    i=$((i + 1))
    run_module "$n" "$force" "$i" "$total"
  done
}
