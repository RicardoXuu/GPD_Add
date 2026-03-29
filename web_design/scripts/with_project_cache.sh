#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WEB_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
CACHE_ROOT="${WEB_ROOT}/data/cache"

if [[ $# -eq 0 ]]; then
  echo "Usage: bash web_design/scripts/with_project_cache.sh <command> [args...]" >&2
  exit 1
fi

mkdir -p "${CACHE_ROOT}/numba" "${CACHE_ROOT}/matplotlib"

export NUMBA_CACHE_DIR="${CACHE_ROOT}/numba"
export MPLCONFIGDIR="${CACHE_ROOT}/matplotlib"

exec "$@"
