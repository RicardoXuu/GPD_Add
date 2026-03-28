#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WEB_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
ENV_FILE="${SCRIPT_DIR}/gpd_web.yml"
ENV_NAME="${1:-gpd_web}"

if ! command -v mamba >/dev/null 2>&1; then
  echo "Error: mamba was not found in PATH." >&2
  echo "Install mamba first, then rerun this script." >&2
  exit 1
fi

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "Error: environment file not found: ${ENV_FILE}" >&2
  exit 1
fi

echo "[gpd_web] using environment file: ${ENV_FILE}"
echo "[gpd_web] target environment: ${ENV_NAME}"

if mamba env list | awk '{print $1}' | grep -Fxq "${ENV_NAME}"; then
  echo "[gpd_web] environment exists, updating with --prune"
  mamba env update -n "${ENV_NAME}" -f "${ENV_FILE}" --prune
else
  echo "[gpd_web] environment does not exist, creating"
  mamba env create -n "${ENV_NAME}" -f "${ENV_FILE}"
fi

cat <<EOF

[gpd_web] installation finished

Activate:
  conda activate ${ENV_NAME}

Run backend:
  uvicorn web_design.backend.app.main:app --reload --host 127.0.0.1 --port 8000

Regenerate local website data when needed:
  python web_design/scripts/export_browser_reference.py
  python web_design/scripts/export_disease_reference.py
  python web_design/scripts/prepare_labeled_pbmc_expression_demo.py
  python web_design/scripts/export_expression_demo.py

Package the site:
  bash web_design/scripts/package_site.sh

Notes:
  - Large web_design runtime data are intentionally kept local and are no longer tracked by Git.
  - Run the export scripts above after checkout or when the upstream GPD/Fig5 resources change.
  - Web root: ${WEB_ROOT}
EOF
