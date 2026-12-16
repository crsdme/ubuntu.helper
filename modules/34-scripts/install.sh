#!/usr/bin/env bash
# scripts_dir — folder for helper run (no timer).
set -euo pipefail
# shellcheck source=../../lib/common.sh
source "$(cd "$(dirname "$0")/../.." && pwd)/lib/common.sh"
load_config

EX="$ROOT_DIR/examples/scripts"
DST="${SCRIPTS_DIR}"
mkdir -p "$DST"
chmod 755 "$DST" 2>/dev/null || true

# seed examples + test.sh (never overwrite existing)
for f in "$EX"/*; do
  [[ -f "$f" ]] || continue
  base="$(basename "$f")"
  if [[ ! -e "$DST/$base" ]]; then
    cp -a "$f" "$DST/$base"
    chmod +x "$DST/$base" 2>/dev/null || true
    ok "script $base → $DST"
  else
    ok "keep $DST/$base"
  fi
done

# ensure test.sh even if examples/ empty somehow
if [[ ! -e "$DST/test.sh" ]]; then
  cat >"$DST/test.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf 'helper run test — OK %s\n' "$(date -Iseconds)"
EOF
  chmod +x "$DST/test.sh"
  ok "script test.sh → $DST"
fi

ok "scripts_dir: $DST"
ok "try: helper run test   |   helper run"
