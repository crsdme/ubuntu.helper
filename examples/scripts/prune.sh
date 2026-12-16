#!/usr/bin/env bash
# Weekly cleanup: docker cache (NO volumes) + apt autoclean.
set -euo pipefail

if command -v docker >/dev/null 2>&1; then
  docker system prune -af || true
  docker builder prune -af || true
fi

if command -v apt-get >/dev/null 2>&1; then
  sudo DEBIAN_FRONTEND=noninteractive apt-get autoremove -y || true
  sudo apt-get autoclean -y || true
fi

echo "prune done $(date -Iseconds)"
