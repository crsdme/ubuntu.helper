#!/usr/bin/env bash
# Run due jobs from ./jobs. Only scripts/NAME (no paths outside).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
JOBS="$ROOT/jobs"
SCRIPTS="$ROOT/scripts"
LOGDIR="$ROOT/log"
STATEDIR="$ROOT/state"
mkdir -p "$LOGDIR" "$STATEDIR" "$SCRIPTS"

[[ -f "$JOBS" ]] || exit 0

now_m="$(date +%-M 2>/dev/null || date +%M | sed 's/^0//')"
now_h="$(date +%-H 2>/dev/null || date +%H | sed 's/^0//')"
now_dom="$(date +%-d 2>/dev/null || date +%d | sed 's/^0//')"
now_mon="$(date +%-m 2>/dev/null || date +%m | sed 's/^0//')"
now_dow="$(date +%w)" # 0=Sun
stamp="$(date +%Y%m%d%H%M)"

match_field() {
  local field="$1" val="$2"
  [[ "$field" == "*" ]] && return 0
  [[ "$field" == "$val" ]] && return 0
  return 1
}

while IFS= read -r line || [[ -n "$line" ]]; do
  line="${line#"${line%%[![:space:]]*}"}"
  [[ -z "$line" || "$line" == \#* ]] && continue

  # m h dom mon dow script
  set -- $line
  [[ $# -ge 6 ]] || continue
  m="$1" h="$2" dom="$3" mon="$4" dow="$5"
  shift 5
  script="$*"
  script="${script##*/}" # basename only
  [[ "$script" =~ ^[A-Za-z0-9._-]+$ ]] || continue

  match_field "$m" "$now_m" || continue
  match_field "$h" "$now_h" || continue
  match_field "$dom" "$now_dom" || continue
  match_field "$mon" "$now_mon" || continue
  match_field "$dow" "$now_dow" || continue

  mark="$STATEDIR/${script}.${stamp}"
  [[ -e "$mark" ]] && continue
  src="$SCRIPTS/$script"
  [[ -f "$src" && -x "$src" ]] || { printf '%s SKIP missing/not +x %s\n' "$(date -Iseconds)" "$script" >>"$LOGDIR/cron.log"; continue; }

  : >"$mark"
  {
    printf '%s START %s\n' "$(date -Iseconds)" "$script"
    bash "$src"
    printf '%s END %s exit=%s\n' "$(date -Iseconds)" "$script" "$?"
  } >>"$LOGDIR/${script}.log" 2>&1
done <"$JOBS"

# prune state older than 2 days
find "$STATEDIR" -type f -mtime +2 -delete 2>/dev/null || true
