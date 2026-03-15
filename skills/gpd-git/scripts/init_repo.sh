#!/usr/bin/env bash
set -euo pipefail

EXPECTED_REPO_ROOT="/Users/mac/Downloads/R_Project/ScAutoAnno/Fig_Plot"
EXPECTED_REMOTE="git@github.com:RicardoXuu/GPD_Add.git"
CURRENT_DIR="$(pwd -P)"

if [[ "$CURRENT_DIR" != "$EXPECTED_REPO_ROOT" ]]; then
  echo "Error: gpd-git must be executed from ${EXPECTED_REPO_ROOT}, but the current directory is ${CURRENT_DIR}." >&2
  exit 1
fi

if [[ ! -d "$EXPECTED_REPO_ROOT" ]]; then
  echo "Error: expected repository root ${EXPECTED_REPO_ROOT} does not exist." >&2
  exit 1
fi

cd "$EXPECTED_REPO_ROOT"

if git rev-parse --git-dir >/dev/null 2>&1; then
  TOP_LEVEL="$(git rev-parse --show-toplevel)"
  if [[ "$TOP_LEVEL" != "$EXPECTED_REPO_ROOT" ]]; then
    echo "Error: current git top-level is ${TOP_LEVEL}, expected ${EXPECTED_REPO_ROOT}." >&2
    exit 1
  fi
else
  git init -b local >/dev/null
fi

if git remote get-url origin >/dev/null 2>&1; then
  CURRENT_REMOTE="$(git remote get-url origin)"
  if [[ "$CURRENT_REMOTE" != "$EXPECTED_REMOTE" ]]; then
    echo "Error: origin is ${CURRENT_REMOTE}, expected ${EXPECTED_REMOTE}." >&2
    exit 1
  fi
else
  git remote add origin "$EXPECTED_REMOTE"
fi

if ! git show-ref --verify --quiet refs/heads/local; then
  CURRENT_BRANCH="$(git branch --show-current 2>/dev/null || true)"
  if [[ -n "$CURRENT_BRANCH" && "$CURRENT_BRANCH" != "local" ]]; then
    git branch local "$CURRENT_BRANCH"
  fi
fi

git checkout local >/dev/null 2>&1 || git checkout -b local >/dev/null 2>&1

echo "Repository root: ${EXPECTED_REPO_ROOT}"
echo "Branch: $(git branch --show-current 2>/dev/null || echo local)"
echo "Origin: $(git remote get-url origin)"
echo "Bootstrap: initialized without commit or push"
