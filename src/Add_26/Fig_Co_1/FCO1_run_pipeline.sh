#!/usr/bin/env bash
# 环境说明：
# - 运行目录：任意目录均可，脚本会自动切回仓库根目录 `Fig_Plot`
# - 推荐运行方式：
#   - `conda run --no-capture-output -n gpd_web bash src/Add_26/Fig_Co_1/FCO1_run_pipeline.sh`
#   - `conda run --no-capture-output -n gpd_web bash src/Add_26/Fig_Co_1/FCO1_run_pipeline.sh --demo-query-programs M0051,M0065,M0019 --steps 01,02,03,04`

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../.." && pwd)"
cd "${REPO_ROOT}"

PYTHON_BIN="${PYTHON_BIN:-python}"
STEPS_CSV="01,02,03"
QUERY_TABLE=""
DEMO_QUERY_PROGRAMS=""
KEEP_TOP_RANK="50"
MIN_GENES="15"
SVD_COMPONENTS="40"
RANDOM_STATE="42"
DRY_RUN=0

export FCO1_CACHE_DIR="${REPO_ROOT}/results/Add_26/Fig_Co_1/.cache"
export MPLCONFIGDIR="${FCO1_CACHE_DIR}/mpl"
export NUMBA_CACHE_DIR="${FCO1_CACHE_DIR}/numba"

mkdir -p "${MPLCONFIGDIR}" "${NUMBA_CACHE_DIR}"


usage() {
  cat <<'EOF'
Usage:
  bash src/Add_26/Fig_Co_1/FCO1_run_pipeline.sh [options]

Options:
  --python PATH_OR_CMD           Python 解释器，默认读取 PYTHON_BIN 或 python
  --steps LIST                   默认 01,02,03；可用值 01,02,03,04 或 all
  --keep-top-rank NUM            默认 50
  --min-genes NUM                默认 15
  --svd-components NUM           默认 40
  --random-state NUM             默认 42
  --query-table PATH             提供 query gene program 表后执行 step 04
  --demo-query-programs CSV      用参考 program 生成 demo query 后执行 step 04
  --dry-run                      只打印命令，不执行
  -h, --help                     显示帮助

Examples:
  conda run --no-capture-output -n gpd_web bash src/Add_26/Fig_Co_1/FCO1_run_pipeline.sh
  conda run --no-capture-output -n gpd_web bash src/Add_26/Fig_Co_1/FCO1_run_pipeline.sh --steps 01,02,03,04 --demo-query-programs M0051,M0065,M0019
EOF
}


log() {
  printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"
}


run_cmd() {
  log "Running: $*"
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    return 0
  fi
  eval "$@"
}


parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --python)
        PYTHON_BIN="$2"
        shift 2
        ;;
      --steps)
        STEPS_CSV="$2"
        shift 2
        ;;
      --keep-top-rank)
        KEEP_TOP_RANK="$2"
        shift 2
        ;;
      --min-genes)
        MIN_GENES="$2"
        shift 2
        ;;
      --svd-components)
        SVD_COMPONENTS="$2"
        shift 2
        ;;
      --random-state)
        RANDOM_STATE="$2"
        shift 2
        ;;
      --query-table)
        QUERY_TABLE="$2"
        shift 2
        ;;
      --demo-query-programs)
        DEMO_QUERY_PROGRAMS="$2"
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
        echo "Unsupported argument: $1" >&2
        usage
        exit 1
        ;;
    esac
  done
}


normalize_steps() {
  local raw="$1"
  if [[ "${raw}" == "all" ]]; then
    echo "01 02 03 04"
    return 0
  fi
  echo "${raw}" | tr ',' ' '
}


has_step() {
  local target="$1"
  [[ " ${STEP_LIST} " == *" ${target} "* ]]
}


parse_args "$@"
STEP_LIST="$(normalize_steps "${STEPS_CSV}")"

if has_step "01"; then
  run_cmd "${PYTHON_BIN} src/Add_26/Fig_Co_1/FCO1_01_build_module_space.py --keep-top-rank ${KEEP_TOP_RANK} --min-genes ${MIN_GENES}"
fi

if has_step "02"; then
  run_cmd "${PYTHON_BIN} src/Add_26/Fig_Co_1/FCO1_02_compute_structure_metrics.py --svd-components ${SVD_COMPONENTS} --random-state ${RANDOM_STATE}"
fi

if has_step "03"; then
  run_cmd "${PYTHON_BIN} src/Add_26/Fig_Co_1/FCO1_03_plot_structure_panels.py"
fi

if has_step "04"; then
  if [[ -n "${QUERY_TABLE}" ]]; then
    run_cmd "${PYTHON_BIN} src/Add_26/Fig_Co_1/FCO1_04_project_query_programs.py --query-table ${QUERY_TABLE}"
  elif [[ -n "${DEMO_QUERY_PROGRAMS}" ]]; then
    run_cmd "${PYTHON_BIN} src/Add_26/Fig_Co_1/FCO1_04_project_query_programs.py --demo-query-programs ${DEMO_QUERY_PROGRAMS}"
  else
    echo "Step 04 requested, but neither --query-table nor --demo-query-programs was provided." >&2
    exit 1
  fi
fi

log "Pipeline completed."
