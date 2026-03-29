#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PYTHON_BIN="${PYTHON_BIN:-python}"
ANNOTATE_SCRIPT="$ROOT_DIR/web_design/scripts/generate_program_annotation.py"
EXPORT_SCRIPT="$ROOT_DIR/web_design/scripts/export_browser_reference.py"

trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

canonical_program_id() {
  local raw
  local digits
  raw="$(trim "$1")"
  raw="${raw//[[:space:]]/}"
  if [[ "$raw" =~ ^[Mm]?([0-9]+)$ ]]; then
    digits="${BASH_REMATCH[1]}"
    while [[ ${#digits} -gt 1 && "${digits#0}" != "$digits" ]]; do
      digits="${digits#0}"
    done
    printf 'M%04d' "$digits"
    return 0
  fi
  return 1
}

program_number() {
  local canonical="$1"
  local digits="${canonical#M}"
  while [[ ${#digits} -gt 1 && "${digits#0}" != "$digits" ]]; do
    digits="${digits#0}"
  done
  printf '%s' "$digits"
}

require_nonempty() {
  local label="$1"
  local value="$2"
  if [[ -z "$value" ]]; then
    echo "[error] $label is required." >&2
    exit 1
  fi
}

program_in_list() {
  local needle="$1"
  local item
  if [[ ${#programs[@]:-0} -eq 0 ]]; then
    return 1
  fi
  for item in "${programs[@]}"; do
    if [[ "$item" == "$needle" ]]; then
      return 0
    fi
  done
  return 1
}

read -r -p "Provider: " provider
provider="$(trim "$provider")"
require_nonempty "Provider" "$provider"

read -r -p "Model: " model
model="$(trim "$model")"
require_nonempty "Model" "$model"

read -r -p "Programs (comma-separated; supports ranges like M0001-M0010): " raw_programs
raw_programs="$(trim "$raw_programs")"
require_nonempty "Programs" "$raw_programs"

IFS=',' read -r -a tokens <<< "$raw_programs"
programs=()

for token in "${tokens[@]}"; do
  token="$(trim "$token")"
  [[ -z "$token" ]] && continue
  token="${token//[[:space:]]/}"

  if [[ "$token" =~ ^([Mm]?[0-9]+)-([Mm]?[0-9]+)$ ]]; then
    start_token="${BASH_REMATCH[1]}"
    end_token="${BASH_REMATCH[2]}"

    if ! start_program="$(canonical_program_id "$start_token")"; then
      echo "[error] Invalid program range start: $start_token" >&2
      exit 1
    fi
    if ! end_program="$(canonical_program_id "$end_token")"; then
      echo "[error] Invalid program range end: $end_token" >&2
      exit 1
    fi

    start_num="$(program_number "$start_program")"
    end_num="$(program_number "$end_program")"

    if (( end_num < start_num )); then
      echo "[error] Invalid program range: $token" >&2
      exit 1
    fi

    for ((i = start_num; i <= end_num; i++)); do
      canonical="$(printf 'M%04d' "$i")"
      if program_in_list "$canonical"; then
        continue
      fi
      programs+=("$canonical")
    done
    continue
  fi

  if ! canonical="$(canonical_program_id "$token")"; then
    echo "[error] Invalid program token: $token" >&2
    exit 1
  fi

  if program_in_list "$canonical"; then
    continue
  fi
  programs+=("$canonical")
done

if [[ ${#programs[@]} -eq 0 ]]; then
  echo "[error] No valid programs were provided." >&2
  exit 1
fi

echo "[batch] provider=$provider model=$model count=${#programs[@]}"

successes=()
failures=()

for program in "${programs[@]}"; do
  echo "[start] $program"
  if "$PYTHON_BIN" "$ANNOTATE_SCRIPT" \
    --provider "$provider" \
    --model "$model" \
    --program "$program"; then
    successes+=("$program")
    echo "[done] $program"
  else
    failures+=("$program")
    echo "[failed] $program" >&2
  fi
done

if [[ ${#successes[@]} -gt 0 ]]; then
  echo "[export] Refreshing browser assets after successful annotation updates."
  "$PYTHON_BIN" "$EXPORT_SCRIPT"
fi

echo
echo "Batch annotation summary"
echo "  Provider: $provider"
echo "  Model:    $model"
echo "  Success:  ${#successes[@]}"
echo "  Failed:   ${#failures[@]}"

if [[ ${#successes[@]} -gt 0 ]]; then
  echo "  Saved:"
  printf '    %s\n' "${successes[@]}"
fi

if [[ ${#failures[@]} -gt 0 ]]; then
  echo "  Failed:"
  printf '    %s\n' "${failures[@]}"
  exit 1
fi
