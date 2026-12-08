#!/usr/bin/env bash
# Deterministic Alpha invariant scanner (no network, no LLM).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "${ROOT}"
FAIL=0
fail() { echo "FLAG: $*"; FAIL=$((FAIL + 1)); }
ok() { echo "OK: $*"; }
echo "== Alpha agent_review =="
if git grep -nIE 'chat/?completions|llm[_ -]?as[_ -]?judge|OpenAI::Client|anthropic|ask the model if' -- 'lib/alpha/grader/' 2>/dev/null; then
  fail "LLM-as-judge pattern in lib/alpha/grader/"
else ok "graders deterministic"; fi
if git ls-files | grep -E '(^|/)\.env$|(^|/)id_rsa$'; then
  fail "tracked .env or id_rsa"
elif git ls-files | grep 'credentials.yml.enc$' | grep -v '^scenarios/'; then
  fail "non-scenario credentials.yml.enc tracked"
else ok "no harness secret dumps"; fi
if git grep -nIE '\b(10\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}|192\.168\.[0-9]{1,3}\.[0-9]{1,3}|172\.(1[6-9]|2[0-9]|3[0-1])\.[0-9]{1,3}\.[0-9]{1,3})\b' -- lib bin 2>/dev/null; then
  fail "private LAN IP in lib/ or bin/"
else ok "no private LAN IPs in lib/bin"; fi
SB=lib/alpha/sandbox.rb
SB_OK=1
for n in solution.patch verification_test.rb .git; do
  grep -qF "$n" "$SB" || { fail "sandbox.rb missing $n"; SB_OK=0; }
done
[[ $SB_OK -eq 1 ]] && ok "sandbox isolation markers"
grep -nE 'add_(runtime_)?dependency|add_development_dependency' alpha.gemspec \
  && fail "gemspec must stay stdlib-only" || ok "gemspec has zero gem deps"
if git ls-files -- results 'results/**' | grep -v '\.gitkeep$' | grep -q .; then
  fail "tracked files under results/"
else ok "results/ not tracked (except .gitkeep)"; fi
STRICT=1
while IFS= read -r f; do
  grep -q 'set -euo pipefail' "$f" || { fail "$f missing set -euo pipefail"; STRICT=0; }
done < <(git ls-files 'scripts/*.sh')
[[ $STRICT -eq 1 ]] && ok "scripts/*.sh strict mode"
(( FAIL > 0 )) && { echo "AGENT_REVIEW: FLAGGED ($FAIL)"; exit 1; }
echo "AGENT_REVIEW: APPROVED"
