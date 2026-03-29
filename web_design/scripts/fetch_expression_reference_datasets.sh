#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RAW_ROOT="$ROOT_DIR/data/reference/expression/raw"

mkdir -p \
  "$RAW_ROOT/brain" \
  "$RAW_ROOT/lung_adenocarcinoma" \
  "$RAW_ROOT/kidney"

download() {
  local url="$1"
  local output="$2"
  if [[ -f "$output" && -s "$output" ]]; then
    printf '[skip] %s\n' "${output#$ROOT_DIR/}"
    return 0
  fi
  printf '[download] %s\n' "${output#$ROOT_DIR/}"
  curl -fsSL -L "$url" -o "$output"
}

inflate_gzip() {
  local input_gz="$1"
  local output_path="$2"
  if [[ -f "$output_path" && -s "$output_path" ]]; then
    printf '[skip] %s\n' "${output_path#$ROOT_DIR/}"
    rm -f "$input_gz"
    return 0
  fi
  printf '[inflate] %s\n' "${output_path#$ROOT_DIR/}"
  gzip -dc "$input_gz" > "$output_path"
  rm -f "$input_gz"
}

# Human brain
download \
  "https://ftp.ncbi.nlm.nih.gov/geo/series/GSE243nnn/GSE243292/suppl/GSE243292_ADsnRNAseq_GEO.h5ad.gz" \
  "$RAW_ROOT/brain/GSE243292_ADsnRNAseq_GEO.h5ad.gz"
inflate_gzip \
  "$RAW_ROOT/brain/GSE243292_ADsnRNAseq_GEO.h5ad.gz" \
  "$RAW_ROOT/brain/GSE243292_ADsnRNAseq_GEO.h5ad"

# Human LUAD
download \
  "https://ndownloader.figshare.com/files/46842640" \
  "$RAW_ROOT/lung_adenocarcinoma/Bischoff_2021_lung_cancer_patient_data_processed_tcells.h5"

# Human kidney
download \
  "https://ftp.ncbi.nlm.nih.gov/geo/samples/GSM7474nnn/GSM7474780/suppl/GSM7474780_S2.rna..h5ad.gz" \
  "$RAW_ROOT/kidney/GSM7474780_S2.rna..h5ad.gz"
inflate_gzip \
  "$RAW_ROOT/kidney/GSM7474780_S2.rna..h5ad.gz" \
  "$RAW_ROOT/kidney/GSM7474780_S2.rna..h5ad"
download \
  "https://ftp.ncbi.nlm.nih.gov/geo/series/GSE234nnn/GSE234788/suppl/GSE234788_GEO_RNA_446267cells_meta.csv.gz" \
  "$RAW_ROOT/kidney/GSE234788_GEO_RNA_446267cells_meta.csv.gz"
inflate_gzip \
  "$RAW_ROOT/kidney/GSE234788_GEO_RNA_446267cells_meta.csv.gz" \
  "$RAW_ROOT/kidney/GSE234788_GEO_RNA_446267cells_meta.csv"

printf '\nFetched reference expression datasets into %s\n' "$RAW_ROOT"
