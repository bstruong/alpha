#!/usr/bin/env bash
# Fail if diff vs default branch exceeds 150 LOC (insertions + deletions).
# Gate for automated Shrek-style code-review APPROVED.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "${ROOT}"

MAX_LOC="${MAX_DIFF_LOC:-150}"

resolve_base() {
  if [[ -n "${DIFF_BASE:-}" ]]; then
    echo "${DIFF_BASE}"
    return 0
  fi
  local candidate
  for candidate in main master; do
    if git rev-parse --verify "refs/heads/${candidate}" >/dev/null 2>&1; then
      echo "${candidate}"
      return 0
    fi
    if git rev-parse --verify "refs/remotes/origin/${candidate}" >/dev/null 2>&1; then
      echo "origin/${candidate}"
      return 0
    fi
  done
  echo "ERROR: could not find default branch (main or master)." >&2
  echo "Set DIFF_BASE=<ref> and re-run." >&2
  exit 2
}

BASE="$(resolve_base)"
SHORTSTAT="$(git diff "${BASE}" --shortstat)"

if [[ -z "${SHORTSTAT}" ]]; then
  INSERTIONS=0
  DELETIONS=0
else
  INSERTIONS="$(echo "${SHORTSTAT}" | grep -oE '[0-9]+ insertion' | grep -oE '[0-9]+' || true)"
  DELETIONS="$(echo "${SHORTSTAT}" | grep -oE '[0-9]+ deletion' | grep -oE '[0-9]+' || true)"
  INSERTIONS="${INSERTIONS:-0}"
  DELETIONS="${DELETIONS:-0}"
fi

TOTAL=$((INSERTIONS + DELETIONS))

echo "Base: ${BASE}"
echo "Diff: ${INSERTIONS} insertions, ${DELETIONS} deletions (total ${TOTAL} LOC)"
echo "Limit: ${MAX_LOC}"

if (( TOTAL > MAX_LOC )); then
  echo "✗ Diff exceeds ${MAX_LOC} LOC — automated APPROVED is disallowed; human review required." >&2
  exit 1
fi

echo "✓ Diff is ≤ ${MAX_LOC} LOC — size gate passed."
exit 0
