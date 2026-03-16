#!/usr/bin/env bash
# 环境说明：
# - 运行目录：任意目录均可，脚本会自动切回仓库根目录 `Fig_Plot`
# - 运行方式：
#   - `bash src/Add_26/Fig_4/F4_run_pipeline.sh`
#   - `bash src/Add_26/Fig_4/F4_run_pipeline.sh --input /path/to/CRC.h5ad`
#   - `bash src/Add_26/Fig_4/F4_run_pipeline.sh --steps 03,04,05`
# - 主要用途：
#   - 在服务器上顺序运行 Figure 4 的 Add_26 Python 管线
#   - 默认执行 `F4_01 -> F4_02 -> F4_03 -> F4_04 -> F4_05`

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../.." && pwd)"

PYTHON_BIN="${PYTHON_BIN:-python3}"

INPUT="data/Colorectal_Cancer/CRC.P2.h5ad"
DOMAIN_COLUMN="leiden_2"
DATASET_ID="CRC.P2"
BIN_SIZE_UM="16"
PROGRAM_METADATA=""
GENE_PROGRAM_TABLE=""
GENE_PROGRAM_GROUP_COL="Group"
GENE_PROGRAM_GENE_COL="Gene"
GENE_PROGRAM_WEIGHT_COL="SampleNum"
GENE_PROGRAM_TOP_N="30"
TOP_PROGRAMS_PER_DOMAIN="4"
HIGH_Z_THRESHOLD="1.0"
MANUAL_DOMAIN_MAP=""
MAX_PROGRAMS="16"
CLIP_Z="2.75"
STRUCTURAL_SPOT_SIZE="5.6"
ZOOM_SPOT_SIZE="5.8"
STEPS_CSV="01,02,03,04,05"
DRY_RUN=0


usage() {
  cat <<'EOF'
Usage:
  bash src/Add_26/Fig_4/F4_run_pipeline.sh [options]

Core options:
  --python PATH                  Python 解释器，默认读取 PYTHON_BIN 或 python3
  --input PATH                   输入 h5ad，默认 data/Colorectal_Cancer/CRC.P2.h5ad
  --domain-column NAME           domain 列名，默认 leiden_2
  --dataset-id TEXT              数据集标签，默认 CRC.P2
  --bin-size-um NUM              bin size，默认 16
  --steps LIST                   执行步骤，默认 01,02,03,04,05
                                 可用值：01,02,03,04,05
                                 也可写：all / export / workflow / domains / matrix / zooms
  --dry-run                      仅打印命令，不真正执行

F4_01 related options:
  --program-metadata PATH        可选 program 注释表
  --gene-program-table PATH      当 h5ad 中没有 program score 时，用该表重算 score
  --gene-program-group-col NAME  默认 Group
  --gene-program-gene-col NAME   默认 Gene
  --gene-program-weight-col NAME 默认 SampleNum
  --gene-program-top-n NUM       默认 30
  --top-programs-per-domain NUM  默认 4
  --high-z-threshold NUM         默认 1.0
  --manual-domain-map PATH       可选 domain -> structural group 手工映射表

F4_03 to F4_05 plotting options:
  --max-programs NUM             Panel C 主图保留的 program 数，默认 16
  --clip-z NUM                   Panel C 热图上限，默认 2.75
  --structural-spot-size NUM     Panel B 点大小，默认 5.6
  --zoom-spot-size NUM           Panel D/E/F 点大小，默认 5.8

Examples:
  bash src/Add_26/Fig_4/F4_run_pipeline.sh
  bash src/Add_26/Fig_4/F4_run_pipeline.sh --input /data/CRC.P2.h5ad --dataset-id CRC.P2.server
  bash src/Add_26/Fig_4/F4_run_pipeline.sh --steps 03,04,05
  bash src/Add_26/Fig_4/F4_run_pipeline.sh --gene-program-table data/Pannetwork.novel.programs.txt
EOF
}


log() {
  printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"
}


die() {
  printf 'Error: %s\n' "$*" >&2
  exit 1
}


print_cmd() {
  local quoted=()
  local token
  for token in "$@"; do
    quoted+=("$(printf '%q' "${token}")")
  done
  printf '%s\n' "${quoted[*]}"
}


run_cmd() {
  log "Running: $(print_cmd "$@")"
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    return 0
  fi
  "$@"
}


require_file() {
  local path="$1"
  [[ -f "${path}" ]] || die "Required file not found: ${path}"
}


to_lower() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]'
}


normalize_step_token() {
  local token
  token="$(to_lower "$1")"
  case "${token}" in
    01|1|export) echo "01" ;;
    02|2|workflow) echo "02" ;;
    03|3|domains|domain|structural) echo "03" ;;
    04|4|matrix) echo "04" ;;
    05|5|zooms|zoom|tumor|tme) echo "05" ;;
    *) return 1 ;;
  esac
}


build_steps() {
  local raw="${1}"
  local raw_lower=""
  local normalized=()
  local token=""
  raw_lower="$(to_lower "${raw}")"
  if [[ "${raw_lower}" == "all" ]]; then
    printf '%s\n' "01 02 03 04 05"
    return 0
  fi

  IFS=',' read -r -a tokens <<< "${raw}"
  for token in "${tokens[@]}"; do
    token="${token// /}"
    [[ -z "${token}" ]] && continue
    token="$(normalize_step_token "${token}")" || die "Unsupported step token: ${token}"
    if [[ "${#normalized[@]}" -eq 0 || " ${normalized[*]} " != *" ${token} "* ]]; then
      normalized+=("${token}")
    fi
  done

  [[ "${#normalized[@]}" -gt 0 ]] || die "No valid steps were parsed from --steps."
  printf '%s\n' "${normalized[*]}"
}


has_step() {
  local target="$1"
  [[ " ${STEP_LIST} " == *" ${target} "* ]]
}


parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --python)
        PYTHON_BIN="$2"
        shift 2
        ;;
      --input)
        INPUT="$2"
        shift 2
        ;;
      --domain-column)
        DOMAIN_COLUMN="$2"
        shift 2
        ;;
      --dataset-id)
        DATASET_ID="$2"
        shift 2
        ;;
      --bin-size-um)
        BIN_SIZE_UM="$2"
        shift 2
        ;;
      --program-metadata)
        PROGRAM_METADATA="$2"
        shift 2
        ;;
      --gene-program-table)
        GENE_PROGRAM_TABLE="$2"
        shift 2
        ;;
      --gene-program-group-col)
        GENE_PROGRAM_GROUP_COL="$2"
        shift 2
        ;;
      --gene-program-gene-col)
        GENE_PROGRAM_GENE_COL="$2"
        shift 2
        ;;
      --gene-program-weight-col)
        GENE_PROGRAM_WEIGHT_COL="$2"
        shift 2
        ;;
      --gene-program-top-n)
        GENE_PROGRAM_TOP_N="$2"
        shift 2
        ;;
      --top-programs-per-domain)
        TOP_PROGRAMS_PER_DOMAIN="$2"
        shift 2
        ;;
      --high-z-threshold)
        HIGH_Z_THRESHOLD="$2"
        shift 2
        ;;
      --manual-domain-map)
        MANUAL_DOMAIN_MAP="$2"
        shift 2
        ;;
      --max-programs)
        MAX_PROGRAMS="$2"
        shift 2
        ;;
      --clip-z)
        CLIP_Z="$2"
        shift 2
        ;;
      --structural-spot-size)
        STRUCTURAL_SPOT_SIZE="$2"
        shift 2
        ;;
      --zoom-spot-size)
        ZOOM_SPOT_SIZE="$2"
        shift 2
        ;;
      --steps)
        STEPS_CSV="$2"
        shift 2
        ;;
      --dry-run)
        DRY_RUN=1
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        die "Unknown option: $1. Use --help to inspect supported flags."
        ;;
    esac
  done
}


main() {
  parse_args "$@"
  STEP_LIST="$(build_steps "${STEPS_CSV}")"

  cd "${REPO_ROOT}"

  command -v "${PYTHON_BIN}" >/dev/null 2>&1 || die "Python interpreter not found: ${PYTHON_BIN}"
  require_file "${INPUT}"

  log "Repository root: ${REPO_ROOT}"
  log "Python: ${PYTHON_BIN}"
  log "Input AnnData: ${INPUT}"
  log "Steps: ${STEP_LIST}"

  if has_step "01"; then
    cmd=(
      "${PYTHON_BIN}" "src/Add_26/Fig_4/F4_01_crc_spatial_exports.py"
      --input "${INPUT}"
      --domain-column "${DOMAIN_COLUMN}"
      --dataset-id "${DATASET_ID}"
      --bin-size-um "${BIN_SIZE_UM}"
      --gene-program-group-col "${GENE_PROGRAM_GROUP_COL}"
      --gene-program-gene-col "${GENE_PROGRAM_GENE_COL}"
      --gene-program-weight-col "${GENE_PROGRAM_WEIGHT_COL}"
      --gene-program-top-n "${GENE_PROGRAM_TOP_N}"
      --top-programs-per-domain "${TOP_PROGRAMS_PER_DOMAIN}"
      --high-z-threshold "${HIGH_Z_THRESHOLD}"
    )
    if [[ -n "${PROGRAM_METADATA}" ]]; then
      cmd+=(--program-metadata "${PROGRAM_METADATA}")
    fi
    if [[ -n "${GENE_PROGRAM_TABLE}" ]]; then
      cmd+=(--gene-program-table "${GENE_PROGRAM_TABLE}")
    fi
    if [[ -n "${MANUAL_DOMAIN_MAP}" ]]; then
      cmd+=(--manual-domain-map "${MANUAL_DOMAIN_MAP}")
    fi
    run_cmd "${cmd[@]}"
  fi

  if [[ "${DRY_RUN}" -eq 0 ]]; then
    require_file "results/Add_26/Fig_4/fig4a_crc_workflow_meta.tsv"
    require_file "results/Add_26/Fig_4/fig4b_domain_mapping_full.tsv"
    require_file "results/Add_26/Fig_4/fig4c_domain_program_top_table.tsv"
    require_file "results/Add_26/Fig_4/fig4c_domain_program_full_matrix.tsv"
    require_file "results/Add_26/Fig_4/fig4def_spatial_labels.tsv"
  else
    log "Dry-run mode: skipping downstream artifact existence checks."
  fi

  if has_step "02"; then
    run_cmd \
      "${PYTHON_BIN}" "src/Add_26/Fig_4/F4_02_crc_workflow_schematic.py" \
      --workflow-meta "results/Add_26/Fig_4/fig4a_crc_workflow_meta.tsv"
  fi

  if has_step "03"; then
    run_cmd \
      "${PYTHON_BIN}" "src/Add_26/Fig_4/F4_03_crc_structural_domains.py" \
      --input "${INPUT}" \
      --domain-column "${DOMAIN_COLUMN}" \
      --domain-map "results/Add_26/Fig_4/fig4b_domain_mapping_full.tsv" \
      --spot-size "${STRUCTURAL_SPOT_SIZE}" \
      --bin-size-um "${BIN_SIZE_UM}"
  fi

  if has_step "04"; then
    run_cmd \
      "${PYTHON_BIN}" "src/Add_26/Fig_4/F4_04_crc_domain_program_matrix.py" \
      --top-table "results/Add_26/Fig_4/fig4c_domain_program_top_table.tsv" \
      --full-table "results/Add_26/Fig_4/fig4c_domain_program_full_matrix.tsv" \
      --domain-map "results/Add_26/Fig_4/fig4b_domain_mapping_full.tsv" \
      --max-programs "${MAX_PROGRAMS}" \
      --clip-z "${CLIP_Z}"
  fi

  if has_step "05"; then
    run_cmd \
      "${PYTHON_BIN}" "src/Add_26/Fig_4/F4_05_crc_tumor_tme_panels.py" \
      --input "${INPUT}" \
      --domain-column "${DOMAIN_COLUMN}" \
      --domain-map "results/Add_26/Fig_4/fig4b_domain_mapping_full.tsv" \
      --spatial-labels "results/Add_26/Fig_4/fig4def_spatial_labels.tsv" \
      --spot-size "${ZOOM_SPOT_SIZE}" \
      --bin-size-um "${BIN_SIZE_UM}"
  fi

  log "Figure 4 pipeline finished."
  log "Main outputs:"
  log "  figures/Add_26/Fig_4/Fig4A_crc_workflow.pdf"
  log "  figures/Add_26/Fig_4/Fig4B_crc_structural_domains.pdf"
  log "  figures/Add_26/Fig_4/Fig4C_crc_domain_programs.pdf"
  log "  figures/Add_26/Fig_4/Fig4D_crc_tumor_domains.pdf"
  log "  figures/Add_26/Fig_4/Fig4E_crc_tme_a.pdf"
  log "  figures/Add_26/Fig_4/Fig4F_crc_tme_b.pdf"
}


main "$@"
