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

ENV_PREFIX="$(mamba env list | awk -v env_name="${ENV_NAME}" '$1 == env_name {print $NF; exit}')"
if [[ -z "${ENV_PREFIX}" ]]; then
  echo "Error: could not resolve the installed prefix for ${ENV_NAME}" >&2
  exit 1
fi

ACTIVATE_HOOK="${ENV_PREFIX}/etc/conda/activate.d/gpd_web_env_vars.sh"
DEACTIVATE_HOOK="${ENV_PREFIX}/etc/conda/deactivate.d/gpd_web_env_vars.sh"

if [[ -f "${ACTIVATE_HOOK}" || -f "${DEACTIVATE_HOOK}" ]]; then
  echo "[gpd_web] removing legacy project-specific activate hooks from the conda environment"
  rm -f "${ACTIVATE_HOOK}" "${DEACTIVATE_HOOK}"
fi

cat <<EOF

[gpd_web] installation finished

Activate:
  conda activate ${ENV_NAME}

Run backend:
  bash web_design/scripts/run_backend.sh

Regenerate local website data when needed:
  bash web_design/scripts/with_project_cache.sh python web_design/scripts/export_browser_reference.py
  bash web_design/scripts/with_project_cache.sh python web_design/scripts/export_disease_reference.py
  bash web_design/scripts/with_project_cache.sh python web_design/scripts/prepare_labeled_pbmc_expression_demo.py
  bash web_design/scripts/with_project_cache.sh python web_design/scripts/export_expression_demo.py

Package the site:
  bash web_design/scripts/package_site.sh

Notes:
  - Large web_design runtime data are intentionally kept local and are no longer tracked by Git.
  - Run the export scripts above after checkout or when the upstream GPD/Fig5 resources change.
  - No project-specific cache variables are written into the conda environment.
  - Project runtime variables are owned by web_design/scripts/with_project_cache.sh.
  - Web root: ${WEB_ROOT}
EOF
