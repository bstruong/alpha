---
skill: rails-react-skill
id: references/verify.md
inject: on-demand
what: "verify failure loop"
how_to_use: "Read after plan-first. Cap retries at 2."
token_budget: small
---

# verify (one loop)

```bash
./bin/ai-dev verify
```

On FAIL: read the first failure hunk only, edit, re-run (max 2 retries). Minitest v1; RSpec detection is reserved.
