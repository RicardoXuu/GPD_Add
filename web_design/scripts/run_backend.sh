#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! command -v uvicorn >/dev/null 2>&1; then
  echo "Error: uvicorn was not found in PATH." >&2
  echo "Activate the website environment first, for example: conda activate gpd_web" >&2
  exit 1
fi

HOST="${GPD_WEB_HOST:-127.0.0.1}"
PORT="${GPD_WEB_PORT:-8000}"
RELOAD="${GPD_WEB_RELOAD:-0}"

CMD=(uvicorn web_design.backend.app.main:app --host "${HOST}" --port "${PORT}")
if [[ "${RELOAD}" != "0" ]]; then
  CMD+=(--reload)
fi

exec "${SCRIPT_DIR}/with_project_cache.sh" "${CMD[@]}"
