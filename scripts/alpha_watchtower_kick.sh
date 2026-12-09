#!/usr/bin/env bash
# Submission-only Alpha campaign launcher for Watchtower.
#
# Creates a self-contained campaign Job from the CronJob template, prints the
# run/Job name, then exits. Safe to power off / disconnect afterward — the Job
# owns Lease, wake, heartbeat, graded execution, and GPU release via
# homelab-k3s `scripts/jarvis-session.sh` (begin → heartbeat-loop → end).
#
# Phase 5: promotable graded campaigns require immutable pins:
#   ALPHA_RUNNER_IMAGE      image@sha256:... (no :latest)
#   ALPHA_GIT_SHA / ALPHA_LAB_GIT_SHA / HOMELAB_GIT_SHA   full 40-char commits
# Dev/diagnostic submits may set ALPHA_ALLOW_MOVING_REFS=1 (not promotable).
#
# Usage:
#   ALPHA_GIT_SHA=... ALPHA_LAB_GIT_SHA=... HOMELAB_GIT_SHA=... \
#     ./scripts/alpha_watchtower_kick.sh
#   ALPHA_RUNNER_IMAGE=registry.watchtower.local/alpha-runner@sha256:... \
#     ./scripts/alpha_watchtower_kick.sh   # override after rebuild/push
#   ALPHA_CAMPAIGN_FROM=ruby ./scripts/alpha_watchtower_kick.sh
#   ALPHA_CAMPAIGN_FROM=react ./scripts/alpha_watchtower_kick.sh
#   ALPHA_CAMPAIGN_FROM=react-ts ./scripts/alpha_watchtower_kick.sh
# Qwen4 std-KV A/B (temp 0; arms noaidev then aidev) — only after JARVIS serves qwen4-stdkv:
#   ALPHA_CAMPAIGN_SCRIPT=scripts/run_qwen4_stdkv_ab.sh \
#     ALPHA_CAMPAIGN_FROM=ruby ./scripts/alpha_watchtower_kick.sh
# Optional Job-pod apiserver override when ClusterIP is flaky (MagicDNS / LAN hostname):
#   ALPHA_JOB_KUBERNETES_SERVICE_HOST=<apiserver-hostname> \
#   ALPHA_JOB_KUBERNETES_SERVICE_PORT=6443 \
#     ./scripts/alpha_watchtower_kick.sh
set -euo pipefail

NS="${ALPHA_K8S_NAMESPACE:-alpha}"
TEMPLATE="${ALPHA_CRONJOB_TEMPLATE:-alpha-campaign}"
FROM="${ALPHA_CAMPAIGN_FROM:-ruby}"
WATCHTOWER_SSH="${WATCHTOWER_SSH:-watchtower}"
CONTEXT="${KUBE_CONTEXT:-}"
LEASE_NS="${JARVIS_K8S_NAMESPACE:-jarvis}"
LEASE_NAME="${JARVIS_LEASE_NAME:-jarvis-gpu}"
ALLOW_MOVING="${ALPHA_ALLOW_MOVING_REFS:-0}"
CAMPAIGN_SCRIPT="${ALPHA_CAMPAIGN_SCRIPT:-}"
JOB_SUFFIX="${ALPHA_JOB_NAME_SUFFIX:-}"
if [[ -z "${JOB_SUFFIX}" && "${CAMPAIGN_SCRIPT}" == *run_qwen4_stdkv_ab* ]]; then
  JOB_SUFFIX="qwen4-stdkv-ab"
fi

# Durable default matches homelab-k3s manifests/watchtower/alpha/runner-image.pin
# (React JS+TS node_modules bake). Override after rebuild/push.
ALPHA_RUNNER_IMAGE="${ALPHA_RUNNER_IMAGE:-registry.watchtower.local/alpha-runner@sha256:bfeb994433026174ab1288b7d40f9cdd6d25ea0a82c8beeebc490d858a8703b8}"

k() {
  if [[ -n "${CONTEXT}" ]]; then
    kubectl --context="${CONTEXT}" "$@"
  elif [[ -n "${KUBERNETES_SERVICE_HOST:-}" ]] || [[ "$(hostname 2>/dev/null || true)" == "watchtower" ]]; then
    kubectl "$@"
  else
    ssh "${WATCHTOWER_SSH}" kubectl "$(printf '%q ' "$@")"
  fi
}

# Apply a local manifest file (ssh kubectl cannot see laptop temp paths).
k_apply_file() {
  local file="$1"
  if [[ -n "${CONTEXT}" ]]; then
    kubectl --context="${CONTEXT}" apply -f "${file}"
  elif [[ -n "${KUBERNETES_SERVICE_HOST:-}" ]] || [[ "$(hostname 2>/dev/null || true)" == "watchtower" ]]; then
    kubectl apply -f "${file}"
  else
    ssh "${WATCHTOWER_SSH}" kubectl apply -f - <"${file}"
  fi
}

is_full_sha() {
  [[ "${1:-}" =~ ^[0-9a-fA-F]{40}$ ]]
}

is_digest_image() {
  local img="${1:-}"
  [[ "${img}" == *"@sha256:"* ]] || [[ "${img}" =~ ^sha256:[0-9a-fA-F]{64}$ ]]
}

require_promotable_pins() {
  local missing=0
  if [[ -z "${ALPHA_RUNNER_IMAGE:-}" ]] || ! is_digest_image "${ALPHA_RUNNER_IMAGE}"; then
    echo "fail: ALPHA_RUNNER_IMAGE must be digest-pinned (image@sha256:...) for graded campaigns" >&2
    missing=1
  fi
  if [[ "${ALPHA_RUNNER_IMAGE:-}" == *":latest"* ]]; then
    echo "fail: ALPHA_RUNNER_IMAGE must not use :latest" >&2
    missing=1
  fi
  for var in ALPHA_GIT_SHA ALPHA_LAB_GIT_SHA HOMELAB_GIT_SHA; do
    local val="${!var:-}"
    if ! is_full_sha "${val}"; then
      echo "fail: ${var} must be a full 40-char commit SHA (got '${val:-empty}')" >&2
      missing=1
    fi
  done
  for var in ALPHA_GIT_REF ALPHA_LAB_GIT_REF HOMELAB_GIT_REF; do
    local val="${!var:-}"
    if [[ -n "${val}" ]] && [[ "${val}" == "main" || "${val}" == "master" || "${val}" == "latest" || "${val}" == "HEAD" ]]; then
      echo "fail: ${var}=${val} is a moving ref — pass the commit SHA via *_GIT_SHA / *_GIT_REF" >&2
      missing=1
    fi
  done
  if [[ "${missing}" -ne 0 ]]; then
    echo "hint: set ALPHA_ALLOW_MOVING_REFS=1 only for non-promotable diagnostics" >&2
    exit 1
  fi
}

if [[ "${ALLOW_MOVING}" != "1" ]]; then
  require_promotable_pins
else
  echo "warn: ALPHA_ALLOW_MOVING_REFS=1 — Job is not promotable (Phase 5)" >&2
fi

# Job names must be RFC 1123 (lowercase). Avoid %Y%m%dT…Z.
stamp="$(date -u +%Y%m%d-%H%M%S)"
if [[ -n "${JOB_SUFFIX}" ]]; then
  job="alpha-campaign-${JOB_SUFFIX}-${stamp}"
else
  job="alpha-campaign-${stamp}"
fi

running="$(k -n "${NS}" get jobs -l app.kubernetes.io/name=alpha-runner \
  -o jsonpath='{range .items[?(@.status.active>0)]}{.metadata.name}{"\n"}{end}' 2>/dev/null || true)"
if [[ -n "${running}" ]]; then
  echo "fail: campaign already running:" >&2
  echo "${running}" >&2
  exit 1
fi

if ! k -n "${NS}" get cronjob "${TEMPLATE}" >/dev/null 2>&1; then
  echo "fail: CronJob ${NS}/${TEMPLATE} missing — deploy homelab-k3s manifests/watchtower/alpha first" >&2
  exit 1
fi

# Optional read-only Lease glance (no acquire / heartbeat / ConfigMap ownership).
lease_holder="$(k -n "${LEASE_NS}" get lease "${LEASE_NAME}" \
  -o jsonpath='{.spec.holderIdentity}' 2>/dev/null || true)"
lease_run="$(k -n "${LEASE_NS}" get lease "${LEASE_NAME}" \
  -o jsonpath='{.metadata.annotations.jarvis\.watchtower/run-id}' 2>/dev/null || true)"
if [[ -n "${lease_holder}" ]]; then
  echo "note: lease/${LEASE_NAME} currently holder=${lease_holder} run-id=${lease_run:-none}"
  echo "      Job entrypoint will CAS-acquire; stale holders expire via Lease TTL + reconciler."
fi

echo "==> creating Job ${NS}/${job} (FROM=${FROM} script=${CAMPAIGN_SCRIPT:-scripts/run_capability_map.sh})"

# Job pod templates are immutable after create — bake env into the manifest first.
tmp="$(mktemp)"
trap 'rm -f "${tmp}"' EXIT
k -n "${NS}" create job "${job}" --from="cronjob/${TEMPLATE}" --dry-run=client -o json >"${tmp}"

# Optional Job-pod apiserver override (ClusterIP flake). Uses ALPHA_JOB_* so the
# local kick shell does not set KUBERNETES_SERVICE_HOST and skip ssh kubectl.
JOB_NAME="${job}" FROM="${FROM}" \
ALPHA_CAMPAIGN_SCRIPT="${CAMPAIGN_SCRIPT}" \
ALPHA_CAMPAIGN_MODELS="${ALPHA_CAMPAIGN_MODELS:-}" \
ALPHA_CAMPAIGN_ARM="${ALPHA_CAMPAIGN_ARM:-}" \
ALPHA_AI_DEV="${ALPHA_AI_DEV:-}" \
ALPHA_TEMPERATURE="${ALPHA_TEMPERATURE:-0}" \
ALPHA_GIT_REF="${ALPHA_GIT_REF:-${ALPHA_GIT_SHA:-}}" \
ALPHA_LAB_GIT_REF="${ALPHA_LAB_GIT_REF:-${ALPHA_LAB_GIT_SHA:-}}" \
HOMELAB_GIT_REF="${HOMELAB_GIT_REF:-${HOMELAB_GIT_SHA:-}}" \
ALPHA_GIT_SHA="${ALPHA_GIT_SHA:-}" \
ALPHA_LAB_GIT_SHA="${ALPHA_LAB_GIT_SHA:-}" \
HOMELAB_GIT_SHA="${HOMELAB_GIT_SHA:-}" \
ALPHA_RUNNER_IMAGE="${ALPHA_RUNNER_IMAGE:-}" \
ALPHA_RUNNER_IMAGE_DIGEST="${ALPHA_RUNNER_IMAGE_DIGEST:-}" \
ALPHA_ALLOW_MOVING_REFS="${ALLOW_MOVING}" \
ALPHA_JOB_KUBERNETES_SERVICE_HOST="${ALPHA_JOB_KUBERNETES_SERVICE_HOST:-}" \
ALPHA_JOB_KUBERNETES_SERVICE_PORT="${ALPHA_JOB_KUBERNETES_SERVICE_PORT:-}" \
python3 - "${tmp}" <<'PY'
import json, os, sys, re
path = sys.argv[1]
doc = json.load(open(path))
container = doc["spec"]["template"]["spec"]["containers"][0]
envs = container.setdefault("env", [])
wanted = {
    "ALPHA_CAMPAIGN_FROM": os.environ["FROM"],
    "JOB_NAME": os.environ["JOB_NAME"],
    "JARVIS_SESSION_RUN_ID": os.environ["JOB_NAME"],
    "ALPHA_JARVIS_DOWN_AFTER": "0",
    "ALPHA_ALLOW_MOVING_REFS": os.environ.get("ALPHA_ALLOW_MOVING_REFS") or "0",
    "ALPHA_TEMPERATURE": os.environ.get("ALPHA_TEMPERATURE") or "0",
}
for key in (
    "ALPHA_CAMPAIGN_SCRIPT",
    "ALPHA_CAMPAIGN_MODELS",
    "ALPHA_CAMPAIGN_ARM",
    "ALPHA_AI_DEV",
    "ALPHA_GIT_REF",
    "ALPHA_LAB_GIT_REF",
    "HOMELAB_GIT_REF",
    "ALPHA_GIT_SHA",
    "ALPHA_LAB_GIT_SHA",
    "HOMELAB_GIT_SHA",
    "ALPHA_RUNNER_IMAGE",
    "ALPHA_RUNNER_IMAGE_DIGEST",
):
    val = os.environ.get(key) or ""
    if val:
        wanted[key] = val

# Bake into the Job pod only (do not confuse the kick client's kubectl routing).
api_host = (os.environ.get("ALPHA_JOB_KUBERNETES_SERVICE_HOST") or "").strip()
if api_host:
    api_port = (os.environ.get("ALPHA_JOB_KUBERNETES_SERVICE_PORT") or "6443").strip() or "6443"
    wanted["KUBERNETES_SERVICE_HOST"] = api_host
    wanted["KUBERNETES_SERVICE_PORT"] = api_port
    wanted["KUBERNETES_SERVICE_PORT_HTTPS"] = api_port

image = os.environ.get("ALPHA_RUNNER_IMAGE") or ""
if image:
    container["image"] = image
    container["imagePullPolicy"] = "IfNotPresent"
    # Prefer digest form already in image; also export digest env for provenance.
    m = re.search(r"@(sha256:[0-9a-fA-F]{64})$", image)
    if m and not wanted.get("ALPHA_RUNNER_IMAGE_DIGEST"):
        wanted["ALPHA_RUNNER_IMAGE_DIGEST"] = m.group(1)

by_name = {e["name"]: e for e in envs if "name" in e}
for k, v in wanted.items():
    if k in by_name:
        by_name[k]["value"] = v
        by_name[k].pop("valueFrom", None)
    else:
        envs.append({"name": k, "value": v})
json.dump(doc, open(path, "w"))
PY

k_apply_file "${tmp}" >/dev/null

echo ""
echo "ok  Job ${job} created in namespace ${NS}"
echo "    run-id / JARVIS_SESSION_RUN_ID=${job}"
echo "    runner_image=${ALPHA_RUNNER_IMAGE:-from-cronjob-template}"
echo "    alpha_sha=${ALPHA_GIT_SHA:-${ALPHA_GIT_REF:-unset}}"
echo "    Safe to power off this machine — campaign runs on Watchtower."
echo "    Job owns jarvis-session begin/heartbeat/end."
echo "    Phone: subscribe ntfy topic 'alpha-campaigns' (server ntfy.watchtower.local)."
echo "    Status: ./scripts/alpha_watchtower_status.sh"
echo "    Review: ./scripts/alpha_watchtower_review.sh"
echo "JOB=${job}"
echo "RUN_ID=${job}"
