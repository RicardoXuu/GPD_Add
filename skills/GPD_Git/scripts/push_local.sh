#!/usr/bin/env bash
set -euo pipefail

EXPECTED_REPO_ROOT="/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot"
EXPECTED_REMOTE="git@github.com:RicardoXuu/GPD_Add.git"
SCRIPT_REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd -P)"

TAG_OVERRIDE=""
SUMMARY_INPUT=""
DO_PUSH=1
FORCE_STAR=0
CHANGELOG_PATH="docs/GIT_PUSH_LOG.md"
CHANGELOG_TIMESTAMP_RE='^## [0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}$'

while [[ $# -gt 0 ]]; do
  case "$1" in
    --tag)
      shift
      if [[ $# -eq 0 ]]; then
        echo "Error: --tag requires a value." >&2
        exit 1
      fi
      if [[ "$1" == *\* ]]; then
        FORCE_STAR=1
      fi
      TAG_OVERRIDE="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
      shift
      ;;
    --star)
      FORCE_STAR=1
      shift
      ;;
    --no-push)
      DO_PUSH=0
      shift
      ;;
    *)
      SUMMARY_INPUT+="${SUMMARY_INPUT:+ }$1"
      shift
      ;;
  esac
done

ensure_expected_repo() {
  if [[ "$SCRIPT_REPO_ROOT" != "$EXPECTED_REPO_ROOT" ]]; then
    echo "Error: GPD_Git is hard-scoped to ${EXPECTED_REPO_ROOT}, but the script is located under ${SCRIPT_REPO_ROOT}." >&2
    exit 1
  fi

  if [[ ! -d "${EXPECTED_REPO_ROOT}/.git" ]]; then
    echo "Error: ${EXPECTED_REPO_ROOT} is not initialized as a git repository. Run bash skills/GPD_Git/scripts/init_repo.sh first." >&2
    exit 1
  fi

  local top_level=""
  top_level="$(git -C "$EXPECTED_REPO_ROOT" rev-parse --show-toplevel)"
  if [[ "$top_level" != "$EXPECTED_REPO_ROOT" ]]; then
    echo "Error: git top-level is ${top_level}, expected ${EXPECTED_REPO_ROOT}." >&2
    exit 1
  fi
}

ensure_remote_origin() {
  local remote_url=""

  if git -C "$EXPECTED_REPO_ROOT" remote get-url origin >/dev/null 2>&1; then
    remote_url="$(git -C "$EXPECTED_REPO_ROOT" remote get-url origin)"
    if [[ "$remote_url" != "$EXPECTED_REMOTE" ]]; then
      echo "Error: origin is ${remote_url}, expected ${EXPECTED_REMOTE}." >&2
      exit 1
    fi
  else
    git -C "$EXPECTED_REPO_ROOT" remote add origin "$EXPECTED_REMOTE"
  fi
}

normalize_tag() {
  local raw="$1"
  raw="${raw%\*}"
  printf '%s\n' "$raw"
}

is_supported_tag() {
  local tag="$1"
  [[ "$tag" =~ ^(test|debug|add_ini|hotpatch|refactor|docs|chore)$ ]]
}

conventional_type_for_tag() {
  local tag="$1"
  case "$tag" in
    hotpatch)
      echo "fix"
      ;;
    refactor)
      echo "refactor"
      ;;
    docs)
      echo "docs"
      ;;
    test)
      echo "test"
      ;;
    debug|add_ini|chore)
      echo "chore"
      ;;
    *)
      echo "chore"
      ;;
  esac
}

conventional_scope_for_tag() {
  local tag="$1"
  case "$tag" in
    hotpatch)
      echo "hotpatch"
      ;;
    debug)
      echo "debug"
      ;;
    add_ini)
      echo "config"
      ;;
    *)
      echo ""
      ;;
  esac
}

normalize_summary() {
  local raw="$1"
  printf '%s' "$raw" | tr '\n\t' '  ' | sed 's/[[:space:]]\+/ /g; s/^ //; s/ $//'
}

write_head_changelog_to() {
  local out_path="$1"
  if git -C "$EXPECTED_REPO_ROOT" cat-file -e "HEAD:${CHANGELOG_PATH}" 2>/dev/null; then
    git -C "$EXPECTED_REPO_ROOT" show "HEAD:${CHANGELOG_PATH}" >"$out_path"
  else
    : >"$out_path"
  fi
}

write_staged_changelog_to() {
  local out_path="$1"
  git -C "$EXPECTED_REPO_ROOT" show ":${CHANGELOG_PATH}" >"$out_path"
}

extract_appended_changelog_lines() {
  local base_file="$1"
  local staged_file="$2"
  local base_size="0"

  base_size="$(wc -c <"$base_file" | tr -d ' ')"
  if [[ "$base_size" -eq 0 ]]; then
    cat "$staged_file"
    return
  fi

  tail -c +"$((base_size + 1))" "$staged_file"
}

extract_latest_changelog_entry() {
  local source_file="$1"
  local last_heading_line=""

  last_heading_line="$(
    rg -n '^## [0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}$' "$source_file" |
      tail -n 1 |
      cut -d: -f1
  )"
  if [[ -z "$last_heading_line" ]]; then
    cat "$source_file"
    return
  fi

  tail -n +"$last_heading_line" "$source_file"
}

validate_changelog_append_only() {
  local base_file="$1"
  local staged_file="$2"
  local base_size="0"
  local staged_size="0"

  base_size="$(wc -c <"$base_file" | tr -d ' ')"
  staged_size="$(wc -c <"$staged_file" | tr -d ' ')"

  if [[ "$staged_size" -lt "$base_size" ]]; then
    echo "Error: ${CHANGELOG_PATH} must only grow during GPD_Git operations." >&2
    exit 1
  fi

  if [[ "$base_size" -gt 0 ]]; then
    if ! head -c "$base_size" "$staged_file" | cmp -s "$base_file" -; then
      echo "Error: ${CHANGELOG_PATH} must be updated by appending at EOF." >&2
      exit 1
    fi
  fi
}

first_nonempty_line() {
  local input="$1"
  printf '%s\n' "$input" | sed '/^[[:space:]]*$/d' | head -n 1
}

normalize_changelog_timestamp() {
  local raw="$1"
  local second_precision_re='^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$'
  if [[ "$raw" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
    printf '%s 00:00\n' "$raw"
    return
  fi
  if [[ "$raw" =~ $second_precision_re ]]; then
    printf '%s\n' "${raw%:*}"
    return
  fi
  printf '%s\n' "$raw"
}

extract_last_changelog_timestamp() {
  local source_file="$1"
  rg -o '^## [0-9]{4}-[0-9]{2}-[0-9]{2}( [0-9]{2}:[0-9]{2}(:[0-9]{2})?)?$' "$source_file" | sed 's/^## //' | tail -n 1
}

validate_changelog_timestamp() {
  local appended_lines="$1"
  local base_file="$2"
  local first_line=""
  local new_timestamp=""
  local prior_timestamp=""
  local base_size="0"

  base_size="$(wc -c <"$base_file" | tr -d ' ')"
  if [[ "$base_size" -eq 0 ]]; then
    first_line="$(printf '%s\n' "$appended_lines" | rg -m1 '^## [0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}$' || true)"
    if [[ -z "$first_line" ]]; then
      echo "Error: new ${CHANGELOG_PATH} files must contain a timestamp heading like '## YYYY-MM-DD HH:MM'." >&2
      exit 1
    fi
  else
    first_line="$(first_nonempty_line "$appended_lines")"
    if [[ ! "$first_line" =~ $CHANGELOG_TIMESTAMP_RE ]]; then
      echo "Error: the first non-empty appended line in ${CHANGELOG_PATH} must be a new timestamp heading." >&2
      exit 1
    fi
  fi

  new_timestamp="$(printf '%s\n' "$first_line" | sed 's/^## //')"
  prior_timestamp="$(extract_last_changelog_timestamp "$base_file" || true)"
  prior_timestamp="$(normalize_changelog_timestamp "$prior_timestamp")"

  if [[ -n "$prior_timestamp" ]] && [[ "$new_timestamp" < "$prior_timestamp" ]]; then
    echo "Error: ${CHANGELOG_PATH} timestamp order is invalid." >&2
    exit 1
  fi
}

is_mechanical_changelog() {
  local changelog_added="$1"

  if printf '%s\n' "$changelog_added" | rg -qi '^[[:space:]-]*((update|updated|modify|modified|change|changed|sync|synced|refactor|refactored)( [0-9]+)? files?|misc updates?)$'; then
    return 0
  fi

  if printf '%s\n' "$changelog_added" | rg -qi 'update [^ ]+(\.[A-Za-z0-9_]+)?([, ]+[^ ]+(\.[A-Za-z0-9_]+)?)+'; then
    return 0
  fi

  if printf '%s\n' "$changelog_added" | rg -qi '^[[:space:]-]*(`[^`]+`|[[:alnum:]_./-]+)(,[[:space:]]*(`[^`]+`|[[:alnum:]_./-]+)){2,}[[:space:]]*$'; then
    return 0
  fi

  return 1
}

is_mechanical_summary() {
  local summary="$1"

  if printf '%s\n' "$summary" | rg -qi '^[[:space:]]*((update|updated|modify|modified|change|changed|sync|synced|refactor|refactored)( [0-9]+)? files?|misc updates?|update staged changes)$'; then
    return 0
  fi

  if printf '%s\n' "$summary" | rg -qi '^update [^ ]+(\.[A-Za-z0-9_]+)?([, ]+[^ ]+(\.[A-Za-z0-9_]+)?)+'; then
    return 0
  fi

  if printf '%s\n' "$summary" | rg -qi '^(`[^`]+`|[[:alnum:]_./-]+)(,[[:space:]]*(`[^`]+`|[[:alnum:]_./-]+)){1,}[[:space:]]*$'; then
    return 0
  fi

  return 1
}

validate_changelog_update() {
  local names="$1"
  local head_file=""
  local staged_file=""
  local changelog_added=""
  local changelog_detail_count=""
  local head_size="0"

  head_file="$(mktemp)"
  staged_file="$(mktemp)"
  trap 'rm -f "$head_file" "$staged_file"' RETURN

  if ! echo "$names" | rg -q "^${CHANGELOG_PATH}$"; then
    echo "Error: ${CHANGELOG_PATH} must be updated before GPD_Git commit." >&2
    exit 1
  fi

  write_head_changelog_to "$head_file"
  write_staged_changelog_to "$staged_file"
  validate_changelog_append_only "$head_file" "$staged_file"

  head_size="$(wc -c <"$head_file" | tr -d ' ')"
  if [[ "$head_size" -eq 0 ]]; then
    changelog_added="$(extract_latest_changelog_entry "$staged_file")"
  else
    changelog_added="$(extract_appended_changelog_lines "$head_file" "$staged_file")"
  fi

  changelog_detail_count="$(
    printf '%s\n' "$changelog_added" |
      sed '/^[[:space:]]*$/d; /^[[:space:]]*#/d' |
      wc -l |
      tr -d ' '
  )"

  if [[ "$changelog_detail_count" -lt 2 ]]; then
    echo "Error: ${CHANGELOG_PATH} must contain at least two non-heading added lines describing this commit." >&2
    exit 1
  fi

  validate_changelog_timestamp "$changelog_added" "$head_file"

  if is_mechanical_changelog "$changelog_added"; then
    echo "Error: ${CHANGELOG_PATH} looks mechanically generated." >&2
    exit 1
  fi

  if echo "$names" | rg -q '^(src/|skills/)'; then
    if ! printf '%s\n' "$changelog_added" | rg -qi '(input|output|inputs|outputs|path|paths|key|keys|write|writes|written|export|exports|artifact|artifacts|figure|figures|table|tables|pdf|png|svg|csv|tsv|html)'; then
      echo "Error: staged changes touch src/ or skills/. ${CHANGELOG_PATH} must describe input/output impact or exported artifacts." >&2
      exit 1
    fi
  fi
}

validate_summary_input() {
  local summary="$1"

  if [[ -z "$summary" ]]; then
    echo "Error: commit summary is required." >&2
    exit 1
  fi

  if is_mechanical_summary "$summary"; then
    echo "Error: commit summary looks mechanical." >&2
    exit 1
  fi
}

auto_tag_from_staged() {
  local names="$1"
  local files_changed="$2"
  local lines_changed="$3"

  local has_ini=0
  local docs_only=1
  local has_debug=0
  local has_test=0
  local has_src=0

  if echo "$names" | rg -q '(^config/|\.ini$|\.ya?ml$|\.gitignore$)'; then
    has_ini=1
  fi
  if echo "$names" | rg -q -i '(debug|tmp|wip)'; then
    has_debug=1
  fi
  if echo "$names" | rg -q '(^|/)(test_|tests?/|.*_test\.|.*\.spec\.)'; then
    has_test=1
  fi
  if echo "$names" | rg -q '^(src/|skills/)'; then
    has_src=1
  fi

  while IFS= read -r f; do
    [[ -z "$f" ]] && continue
    if [[ ! "$f" =~ \.(md|rst|txt)$ ]] && [[ "$f" != "Agent.md" ]]; then
      docs_only=0
      break
    fi
  done <<< "$names"

  if [[ "$has_ini" -eq 1 ]]; then
    echo "add_ini"
  elif [[ "$docs_only" -eq 1 ]]; then
    echo "docs"
  elif [[ "$has_debug" -eq 1 ]]; then
    echo "debug"
  elif [[ "$has_test" -eq 1 ]]; then
    echo "test"
  elif [[ "$files_changed" -ge 8 || "$lines_changed" -ge 400 ]]; then
    echo "refactor"
  elif [[ "$has_src" -eq 1 && "$files_changed" -le 3 && "$lines_changed" -le 120 ]]; then
    echo "hotpatch"
  else
    echo "chore"
  fi
}

ensure_expected_repo
ensure_remote_origin

if git -C "$EXPECTED_REPO_ROOT" show-ref --verify --quiet refs/heads/local; then
  git -C "$EXPECTED_REPO_ROOT" checkout local >/dev/null
else
  git -C "$EXPECTED_REPO_ROOT" checkout -b local >/dev/null
fi

CURRENT_BRANCH="$(git -C "$EXPECTED_REPO_ROOT" branch --show-current)"
if [[ "$CURRENT_BRANCH" != "local" ]]; then
  echo "Error: branch check failed, current branch is '${CURRENT_BRANCH}', expected 'local'." >&2
  exit 1
fi

git -C "$EXPECTED_REPO_ROOT" add -A

if git -C "$EXPECTED_REPO_ROOT" diff --cached --quiet; then
  echo "No staged changes after git add -A; skipping commit/push."
  exit 0
fi

NAMES="$(git -C "$EXPECTED_REPO_ROOT" diff --cached --name-only)"
FILES_CHANGED="$(echo "$NAMES" | sed '/^$/d' | wc -l | tr -d ' ')"
LINES_CHANGED="$(git -C "$EXPECTED_REPO_ROOT" diff --cached --numstat | awk '{i+=$1; d+=$2} END{print i+d+0}')"

validate_changelog_update "$NAMES"

if [[ -n "$TAG_OVERRIDE" ]]; then
  TAG="$(normalize_tag "$TAG_OVERRIDE")"
  if ! is_supported_tag "$TAG"; then
    echo "Error: unsupported override tag '${TAG}'. Use one of: test, debug, add_ini, hotpatch, refactor, docs, chore." >&2
    exit 1
  fi
else
  TAG="$(auto_tag_from_staged "$NAMES" "$FILES_CHANGED" "$LINES_CHANGED")"
fi

STAR=""
if [[ "$FORCE_STAR" -eq 1 ]]; then
  STAR="*"
fi

SUMMARY="$(normalize_summary "$SUMMARY_INPUT")"
validate_summary_input "$SUMMARY"

TS="$(date '+%Y/%m/%d/%H:%M')"
CC_TYPE="$(conventional_type_for_tag "$TAG")"
CC_SCOPE="$(conventional_scope_for_tag "$TAG")"
if [[ -n "$CC_SCOPE" ]]; then
  CC_SUBJECT="${CC_TYPE}(${CC_SCOPE}): ${SUMMARY}"
else
  CC_SUBJECT="${CC_TYPE}: ${SUMMARY}"
fi
COMMIT_MSG="local: ${TAG}${STAR} ${TS} ${CC_SUBJECT}"

git -C "$EXPECTED_REPO_ROOT" commit -m "$COMMIT_MSG"
if [[ "$DO_PUSH" -eq 1 ]]; then
  git -C "$EXPECTED_REPO_ROOT" push -u origin local
  PUSH_RESULT="pushed"
else
  PUSH_RESULT="deferred (--no-push)"
fi

echo "Branch: $CURRENT_BRANCH"
echo "Tag: $TAG"
echo "Commit: $COMMIT_MSG"
echo "Push: $PUSH_RESULT"
