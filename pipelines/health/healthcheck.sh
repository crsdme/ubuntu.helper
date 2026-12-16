#!/usr/bin/env bash
# Lightweight host health checks. Exit 1 if any critical issue.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ENV_FILE="${HEALTH_ENV:-$SCRIPT_DIR/health.env}"
[[ -f "$ENV_FILE" ]] && source "$ENV_FILE"

DISK_WARN_PCT="${DISK_WARN_PCT:-85}"
DISK_CRIT_PCT="${DISK_CRIT_PCT:-92}"
MEM_WARN_PCT="${MEM_WARN_PCT:-90}"
CHECK_DOCKER="${CHECK_DOCKER:-1}"
LOG_FILE="${LOG_FILE:-$SCRIPT_DIR/health.log}"
STATUS_FILE="${STATUS_FILE:-$SCRIPT_DIR/status.txt}"

issues=0
warns=0
lines=()

note() { lines+=("$1"); }
fail() { note "CRIT  $1"; issues=$((issues + 1)); }
warn() { note "WARN  $1"; warns=$((warns + 1)); }
ok()   { note "OK    $1"; }

# disk on /
usage="$(df -P / | awk 'NR==2 {gsub(/%/,"",$5); print $5}')"
if [[ "${usage:-0}" -ge "$DISK_CRIT_PCT" ]]; then
  fail "disk / at ${usage}% (crit>=${DISK_CRIT_PCT})"
elif [[ "${usage:-0}" -ge "$DISK_WARN_PCT" ]]; then
  warn "disk / at ${usage}% (warn>=${DISK_WARN_PCT})"
else
  ok "disk / at ${usage}%"
fi

# memory
if [[ -r /proc/meminfo ]]; then
  total="$(awk '/MemTotal:/ {print $2}' /proc/meminfo)"
  avail="$(awk '/MemAvailable:/ {print $2}' /proc/meminfo)"
  if [[ "${total:-0}" -gt 0 ]]; then
    used_pct=$(( (total - avail) * 100 / total ))
    if [[ "$used_pct" -ge "$MEM_WARN_PCT" ]]; then
      warn "memory used ${used_pct}% (warn>=${MEM_WARN_PCT})"
    else
      ok "memory used ${used_pct}%"
    fi
  fi
fi

# reboot required
if [[ -f /var/run/reboot-required ]]; then
  warn "reboot required ($(cat /var/run/reboot-required.pkgs 2>/dev/null | tr '\n' ' ' | head -c 120))"
else
  ok "no reboot-required flag"
fi

# docker
if [[ "$CHECK_DOCKER" == "1" ]] && command -v docker >/dev/null 2>&1; then
  if ! docker info >/dev/null 2>&1; then
    warn "docker installed but daemon not reachable"
  else
    exited="$(docker ps -aq -f status=exited 2>/dev/null | wc -l | tr -d ' ')"
    unhealthy="$(docker ps -q -f health=unhealthy 2>/dev/null | wc -l | tr -d ' ')"
    running="$(docker ps -q 2>/dev/null | wc -l | tr -d ' ')"
    ok "docker running=${running} exited=${exited} unhealthy=${unhealthy}"
    [[ "${unhealthy:-0}" -gt 0 ]] && fail "docker unhealthy containers: $unhealthy"
    # many exited can be normal; only warn if a lot
    [[ "${exited:-0}" -gt 10 ]] && warn "many exited containers: $exited"
  fi
else
  ok "docker check skipped"
fi

# load
load1="$(awk '{print $1}' /proc/loadavg)"
cpus="$(nproc 2>/dev/null || echo 1)"
ok "load1=${load1} cpus=${cpus}"

ts="$(date -Iseconds)"
{
  echo "time=$ts"
  echo "critical=$issues"
  echo "warnings=$warns"
  printf '%s\n' "${lines[@]}"
} | tee "$STATUS_FILE" >/dev/null

mkdir -p "$(dirname "$LOG_FILE")"
{
  echo "---- $ts crit=$issues warn=$warns ----"
  printf '%s\n' "${lines[@]}"
} >> "$LOG_FILE"

# keep log small
if [[ -f "$LOG_FILE" ]]; then
  tail -n 500 "$LOG_FILE" > "${LOG_FILE}.tmp" && mv "${LOG_FILE}.tmp" "$LOG_FILE"
fi

printf '%s\n' "${lines[@]}"
if [[ "$issues" -gt 0 ]]; then
  exit 1
fi
exit 0
