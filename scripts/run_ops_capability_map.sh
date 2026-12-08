#!/usr/bin/env bash
# Ops / productivity / Sapphire chat evals moved to FRIDAY.
# See https://github.com/bstruong/friday and scripts there (run_ops_capability_map.sh).
set -euo pipefail
echo "error: ops capability maps live in FRIDAY (bstruong/friday), not Alpha." >&2
echo "hint: cd ../friday && ./scripts/run_ops_capability_map.sh "$@"" >&2
exit 1
