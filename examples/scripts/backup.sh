#!/usr/bin/env bash
# Best-practice starter: folder archives + docker DB dumps.
# Edit PATHS / DB_CONTAINERS below. Lives in scripts_dir (helper run / cron).
set -euo pipefail

KEEP_DAYS="${KEEP_DAYS:-14}"
BACKUP_ROOT="${BACKUP_ROOT:-$HOME/services/backups}"
# relative to $HOME, one per line
PATHS="${PATHS:-apps
services/data}"
# empty = auto-detect postgres/mysql/mariadb containers
DB_CONTAINERS="${DB_CONTAINERS:-}"

STAMP="$(date +%Y%m%d-%H%M%S)"
DEST="$BACKUP_ROOT/$STAMP"
mkdir -p "$DEST/paths" "$DEST/db"

while IFS= read -r rel; do
  rel="${rel#"${rel%%[![:space:]]*}"}"
  [[ -z "$rel" || "$rel" == \#* ]] && continue
  src="$HOME/$rel"
  [[ -e "$src" ]] || continue
  name="$(printf '%s' "$rel" | sed 's#[/ ]#_#g')"
  tar -C "$HOME" -czf "$DEST/paths/${name}.tgz" "$rel"
  echo "ok $rel"
done <<<"$PATHS"

if command -v docker >/dev/null 2>&1; then
  dump() {
    local cid="$1" name="$2" image="$3"
    case "$image" in
      *postgres*)
        docker exec "$cid" sh -c 'pg_dumpall -U "${POSTGRES_USER:-postgres}"' \
          >"$DEST/db/pg-${name}.sql" || true
        ;;
      *mysql*|*mariadb*)
        docker exec "$cid" sh -c 'mysqldump -u root -p"$MYSQL_ROOT_PASSWORD" --all-databases' \
          >"$DEST/db/mysql-${name}.sql" || true
        ;;
    esac
  }
  if [[ -n "$DB_CONTAINERS" ]]; then
    IFS=',' read -ra names <<<"$DB_CONTAINERS"
    for name in "${names[@]}"; do
      name="$(echo "$name" | tr -d '[:space:]')"
      cid="$(docker ps -q -f "name=$name" | head -1 || true)"
      [[ -z "$cid" ]] && continue
      dump "$cid" "$name" "$(docker inspect -f '{{.Config.Image}}' "$cid")"
    done
  else
    while read -r cid name; do
      [[ -z "${cid:-}" ]] && continue
      image="$(docker inspect -f '{{.Config.Image}}' "$cid" 2>/dev/null || true)"
      case "$image" in *postgres*|*mysql*|*mariadb*) dump "$cid" "$name" "$image" ;; esac
    done < <(docker ps --format '{{.ID}} {{.Names}}' 2>/dev/null || true)
  fi
fi

find "$BACKUP_ROOT" -mindepth 1 -maxdepth 1 -type d -mtime "+$KEEP_DAYS" -exec rm -rf {} + 2>/dev/null || true
echo "done $DEST"
