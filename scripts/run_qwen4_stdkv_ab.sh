#!/usr/bin/env bash
# Watchtower graded Job driver: qwen4-stdkv A/B at temperature 0.
#
# Arm A (noaidev): ALPHA_AI_DEV=0 — sandbox strips vendored ./bin/ai-dev.
# Arm B (aidev):   ALPHA_AI_DEV=1 — helper remains optional when present.
# Same scenarios (ALPHA_CAMPAIGN_FROM), pinned SHAs, model alias qwen4-stdkv.
# Wall-clock minutes/task + MTP-by-temperature live in Report aggregate.
#
# Submit via alpha_watchtower_kick.sh with:
#   ALPHA_CAMPAIGN_SCRIPT=scripts/run_qwen4_stdkv_ab.sh
# Do not use the workstation as the graded runner host.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DRIVER="${ROOT}/scripts/run_capability_map.sh"

export ALPHA_TEMPERATURE="${ALPHA_TEMPERATURE:-0}"
export ALPHA_CAMPAIGN_MODELS="${ALPHA_CAMPAIGN_MODELS:-qwen4-stdkv}"
export ALPHA_CAMPAIGN_MODE="${ALPHA_CAMPAIGN_MODE:-full}"

run_arm() {
  local arm="$1"
  local ai_dev="$2"
  echo "===== qwen4-stdkv AB arm=${arm} ALPHA_AI_DEV=${ai_dev} temp=${ALPHA_TEMPERATURE} ====="
  export ALPHA_CAMPAIGN_ARM="${arm}"
  export ALPHA_AI_DEV="${ai_dev}"
  "${DRIVER}"
}

run_arm noaidev 0
run_arm aidev 1
