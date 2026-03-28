#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DIST_DIR="${ROOT_DIR}/dist"
STAMP="$(date +"%Y%m%d_%H%M%S")"
PACKAGE_NAME="gpd_web_design_${STAMP}.tar.gz"

mkdir -p "${DIST_DIR}"

tar -czf "${DIST_DIR}/${PACKAGE_NAME}" \
  -C "${ROOT_DIR}" \
  site \
  backend \
  docs \
  data \
  README.md \
  AGENT.md \
  MEMORY.md

echo "Created package: ${DIST_DIR}/${PACKAGE_NAME}"
