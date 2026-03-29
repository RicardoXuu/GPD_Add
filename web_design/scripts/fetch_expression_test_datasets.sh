#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RAW_DIR="$ROOT_DIR/data/reference/expression/raw"

mkdir -p "$RAW_DIR"

download() {
  local url="$1"
  local output="$2"
  if [[ -f "$output" && -s "$output" ]]; then
    printf '[skip] %s\n' "$(basename "$output")"
    return 0
  fi
  printf '[download] %s\n' "$(basename "$output")"
  curl -fsSL -L "$url" -o "$output"
}

download_ipv4() {
  local url="$1"
  local output="$2"
  if [[ -f "$output" && -s "$output" ]]; then
    printf '[skip] %s\n' "$(basename "$output")"
    return 0
  fi
  printf '[download] %s\n' "$(basename "$output")"
  curl -4 -fsSL -L "$url" -o "$output"
}

ensure_uncompressed_h5ad() {
  local gz_path="$1"
  local h5ad_path="$2"
  if [[ -f "$h5ad_path" && -s "$h5ad_path" ]]; then
    printf '[skip] %s\n' "$(basename "$h5ad_path")"
    rm -f "$gz_path"
    return 0
  fi
  printf '[inflate] %s\n' "$(basename "$h5ad_path")"
  gzip -dc "$gz_path" > "$h5ad_path"
  rm -f "$gz_path"
}

download "https://ftp.ncbi.nlm.nih.gov/geo/samples/GSM6416nnn/GSM6416058/suppl/GSM6416058_RNA_PBMC.h5ad.gz" \
  "$RAW_DIR/GSM6416058_RNA_PBMC.h5ad.gz"
ensure_uncompressed_h5ad \
  "$RAW_DIR/GSM6416058_RNA_PBMC.h5ad.gz" \
  "$RAW_DIR/GSM6416058_RNA_PBMC.h5ad"

download "https://ftp.ncbi.nlm.nih.gov/geo/samples/GSM6190nnn/GSM6190775/suppl/GSM6190775_MGH105.h5ad.gz" \
  "$RAW_DIR/GSM6190775_MGH105.h5ad.gz"
ensure_uncompressed_h5ad \
  "$RAW_DIR/GSM6190775_MGH105.h5ad.gz" \
  "$RAW_DIR/GSM6190775_MGH105.h5ad"

download_ipv4 "https://huggingface.co/datasets/MICS-Lab/novae/resolve/main/human/brain/DLPFC_151673.h5ad?download=true" \
  "$RAW_DIR/DLPFC_151673.h5ad"

printf '\nFetched expression-page test datasets into %s\n' "$RAW_DIR"
