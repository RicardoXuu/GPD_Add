#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WEB_ROOT="${REPO_ROOT}/web_design"
DIST_DIR="${WEB_ROOT}/dist"
STAMP="$(date +"%Y%m%d_%H%M%S")"
PACKAGE_NAME="web_design_server_test_${STAMP}.tar.gz"
PACKAGE_PATH="${DIST_DIR}/${PACKAGE_NAME}"

mkdir -p "${DIST_DIR}"

EXCLUDES=(
  --exclude='web_design/archive'
  --exclude='web_design/dist'
  --exclude='web_design/**/.DS_Store'
  --exclude='web_design/data/uploads/6b65e89868b9.h5ad'
  --exclude='web_design/data/derived/expression_runs/6b65e89868b9'
  --exclude='web_design/data/reference/expression/raw/DLPFC_151673.h5ad'
  --exclude='web_design/data/reference/expression/raw/GSM6190775_MGH105.h5ad'
  --exclude='web_design/data/reference/expression/raw/brain'
  --exclude='web_design/data/reference/expression/raw/kidney'
  --exclude='web_design/data/reference/expression/raw/lung_adenocarcinoma'
  --exclude='web_design/data/reference/expression/processed/brain'
  --exclude='web_design/data/reference/expression/processed/kidney'
  --exclude='web_design/data/reference/expression/processed/lung_adenocarcinoma'
  --exclude='web_design/data/reference/expression/processed/gbm_mgh105_gsm6190775_upload_ready.h5ad'
  --exclude='web_design/data/reference/expression/processed/visium_dlpfc_151673_upload_ready.h5ad'
)

tar -czf "${PACKAGE_PATH}" \
  -C "${REPO_ROOT}" \
  "${EXCLUDES[@]}" \
  web_design

echo "Created package: ${PACKAGE_PATH}"
