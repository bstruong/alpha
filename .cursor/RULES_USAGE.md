# Cursor rules usage — Alpha code review

Two free layers: CI deterministic gates (`.github/workflows/review.yml`) + Composer Shrek (`.cursor/rules/code-review.mdc`). No paid APIs, API keys, or hosted AI review.

## 1. Automated gates (CI)

On each PR, `Review` runs `./scripts/check-diff-size.sh` vs the PR base (hard **150 LOC**; override only with `large-change-approved`), `./scripts/agent_review.sh` (no network/LLM), and one sticky comment (`<!-- alpha-shrek-review -->`) with `Verdict: APPROVED` or `Verdict: FLAGGED`.

```bash
DIFF_BASE=origin/main ./scripts/check-diff-size.sh
./scripts/agent_review.sh
```

## 2. Manual / Cursor layer (checks 1–5)

Attach `@git diff main..HEAD`, `@code-review.mdc`, and one-sentence PR intent. Intent / Alignment / Correctness / Safety / Best Practices sit on top of CI and are still required for merge `APPROVED`.

Optional (not a dependency): same prompt against a local Ollama model — never wire paid cloud LLM review into Actions.

## Notes

- Clean → `APPROVED` + 1–2 residual-risk bullets; else issue bullets only.
- Prefer small PRs; oversized diffs fail the hard size gate until split or labeled.
