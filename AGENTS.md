# Alpha — Agent & Harness Conventions

Headless evaluation and benchmarking harness for self-hosted open-weight LLMs (Ruby/Rails/Hotwire/React coding focus). Ops / Sapphire / productivity chat evals live in [FRIDAY](https://github.com/bstruong/friday) ([friday-labs](https://github.com/bstruong/friday-labs) for evidence).

## Stack & Commands
- **Runtime:** Pure Ruby 4.0.7 CLI (`mise exec -- ruby ...`, zero runtime gems).
- **Preflight:** `mise exec -- bin/alpha doctor`
- **Zero-model self-test:** `mise exec -- bin/alpha oracle --scenario qwen36-daily` (or `--task <name>`)
- **Unit tests:** `mise exec -- bundle exec rake test`
- **Lint:** `mise exec -- bundle exec rubocop`
- **PR review:** Composer Shrek agent per `.cursor/rules/code-review.mdc` (see `.cursor/RULES_USAGE.md`). No paid-API / GHA LLM reviewer. Merge when CI is green and Shrek says `APPROVED`; do not send PRs to Brian.
- **Watchtower campaigns (graded suites):** submit with `scripts/alpha_watchtower_kick.sh`, then disconnect — the Job owns `jarvis-session` begin/heartbeat/end. Requires [homelab-k3s#41](https://github.com/bstruong/homelab-k3s/pull/41) deployed. Status: `scripts/alpha_watchtower_status.sh` (reads `lease/jarvis-gpu`). Review: `scripts/alpha_watchtower_review.sh`. Optional promote: `scripts/alpha_watchtower_pull.sh`. Local campaign script runs are diagnostic only and are not graded evidence.

## Core Invariants
1. **Deterministic Graders Only:** Never use an LLM to judge whether a task passed. All graders (`lib/alpha/grader/`) must use deterministic exit codes, Minitest/RSpec assertions, AST checks, or JSON schema validation.
2. **Disposable vs. Permanent Output (`CONVENTIONS.md`):**
   - `results/` is strictly for regenerable trial outputs and intermediate traces (gitignored).
   - Local `qualifications/*.json` is gitignored scratch from `bin/alpha qualify`; publish shipping campaigns in [alpha-lab](https://github.com/bstruong/alpha-lab).
3. **Inference Endpoint:**
   - Configure via `OPENAI_BASE_URL` or `LLAMA_SERVER_URL` (OpenAI-compatible HTTP API).
   - Default for local scripts is `http://127.0.0.1:8080`. Never hardcode LAN IPs or private hostnames in tracked code.
4. **Sandbox Isolation:** Sandboxes under `lib/alpha/sandbox.rb` copy the target app without `.git` history so the evaluated agent cannot inspect `solution.patch` or `verification_test.rb`.

## Reproduce: cloud vs homelab

| Verify | Cloud agent | Homelab (morning/evening) |
|---|---|---|
| Unit, lint, CI | Run the verification commands in this file | Same checks via GitHub Actions or configured self-hosted runners |
| Integration needing lab services | Explicitly enabled stubs, offline mode, or recorded synthetic fixtures | Operator runs real services from a handoff checklist |
| Cluster apply or secret sealing | Open a manifest PR only; never apply or seal | Operator or Grok Bot applies after review |
| GPU or local inference | Use an explicit stub or report the check as not run | Operator runs `<gpu-node>` / local server from a handoff |

Cloud agents cannot reach the homelab. Do not create tunnels or join a VPN. If verification needs the lab, write a short handoff in the PR with the repository, commands, required permissions, and pass/fail criteria, using placeholders and never secret values. Report lab-only checks as pending until the operator confirms them.

## Shared agent skills

Read only the matching skill on demand. New skills use `name`, `description`, `triggers`, and `lane` (`cloud`, `homelab`, `either`) frontmatter, followed by Purpose, Steps, Done when, No-gos, and Public-repo placeholders.

- [public-repo-leak-check](.cursor/skills/public-repo-leak-check/SKILL.md) — before committing, pushing, or opening a PR
- [stub-vs-real](.cursor/skills/stub-vs-real/SKILL.md) — when using or reviewing stubs and offline modes

Fill in `.github/pull_request_template.md` for each PR: one-sentence Intent, Given/When/Then scenarios mapped 1:1 to ordinary tests, and cloud versus homelab verification.
