# Alpha

[![CI](https://github.com/bstruong/alpha/actions/workflows/ci.yml/badge.svg)](https://github.com/bstruong/alpha/actions/workflows/ci.yml)

Headless evaluation harness for self-hosted open-weight LLMs on real coding tasks in Ruby/Rails, Hotwire, and React (JavaScript and TypeScript). Productivity chat / Sapphire ops evals live in [FRIDAY](https://github.com/bstruong/friday) with evidence in [friday-labs](https://github.com/bstruong/friday-labs).

Alpha runs deterministic scenarios against a local OpenAI-compatible inference endpoint (llama-server, vLLM, Ollama, and similar) and grades results without LLM judges. Results and qualifications are written locally and gitignored; sanitized campaign artifacts live in [alpha-lab](https://github.com/bstruong/alpha-lab). It is aimed at models you run yourself, not frontier API benchmarking.

## Stack

| Piece | Version |
|-------|---------|
| Ruby | **4.0.7** (`.ruby-version` / `.mise.toml`) |
| Framework | Pure Ruby CLI (stdlib only at runtime) |
| Inference | OpenAI-compatible HTTP API on your hardware (e.g. llama-server) |

## Layout

```
lib/alpha/            # Harness domain: Scenario, Task, Sandbox, Grader, Executor, Runner, Report
bin/alpha             # CLI: oracle, run, qualify, doctor, version
scenarios/            # Coding suites (ruby-coding, react-coding, react-coding-ts, …)
engine/               # llama-server presets and lifecycle helpers
harness/pi/           # Pi coding-agent wiring
prompts/              # Prompt presets
qualifications/       # Local qualify output (gitignored JSON; publish campaigns in alpha-lab)
results/              # Regenerable run output (gitignored)
```

## Scenario suites

| Suite | Stack | Levels | Tasks |
|-------|-------|--------|------:|
| `ruby-coding` | Ruby services on Rails 8 | L0-L3 | 4 |
| `qwen36-daily` | Ruby on Rails | L0-L3 | 9 |
| `scoped-coding` | Ruby on Rails (scoped/security) | L0-L1 | 4 |
| `frontend-coding` | HTML/CSS/JS on Rails 8 | L0-L3 | 4 |
| `hotwire-coding` | Rails Hotwire (Turbo/Stimulus) | L0-L4 | 5 |
| `react-coding` | React 19 + JSX (Vite) | L1-L4 | 6 |
| `react-coding-ts` | React 19 + TypeScript (Vite) | L1-L4 | 6 |

`web-rails`, `web-react`, and `web-react-ts` are shared base apps, not runnable suites. Ops / Sapphire chat batteries (`email-triage`, `pii-scrubbing`, `ocr-extraction`, `vault-*`) moved to [FRIDAY](https://github.com/bstruong/friday).

### React suites

React suites use React 19 with Vite, Vitest, React Testing Library, and jsdom. `react-coding-ts` adds TypeScript. The same tasks run in JSX and TSX. Levels go from L1 component fixes to an L4 multi-file note board (`useNotes`, `NoteBoard`, `NoteList`). Grading runs a smoke Vitest pass, then product tests that assert rendered behavior, then a check that no files outside the allowed paths changed.

## Grading

Deterministic graders only: `MinitestFile`, `JsonSchema`, `PatternDeny`, and `AstDeny`. No LLM judges.

## Quick start

```bash
# Ruby via mise (recommended)
mise install          # reads .mise.toml → ruby 4.0.7
bundle install

# Point at your self-hosted OpenAI-compatible endpoint
export OPENAI_BASE_URL="http://127.0.0.1:8080/v1"

bin/alpha help
bin/alpha doctor
bin/alpha run --scenario qwen36-daily --model <name>     # Rails daily gate
bin/alpha run --scenario react-coding --model <name>     # React (JSX)
bin/alpha run --scenario react-coding-ts --model <name>  # React (TypeScript)
bin/alpha qualify --run <run_id>                         # emit qualification artifact
bundle exec rake test                                    # or: bin/ci
```

## Verify (no GPU)

Zero-model self-test of tasks and deterministic graders (no inference endpoint required):

```bash
bundle install
bin/alpha oracle --scenario qwen36-daily
bin/alpha oracle --scenario react-coding
bin/alpha oracle --scenario react-coding-ts
```

Expect every task in the scenario to pass under the oracle path. Use this before pointing `OPENAI_BASE_URL` at a live server.

## Configuration

| Variable | Purpose |
|----------|---------|
| `OPENAI_BASE_URL` | Chat completions base (preferred), e.g. `http://127.0.0.1:8080/v1` |
| `LLAMA_SERVER_URL` | Alternate base URL if `OPENAI_BASE_URL` is unset |
| `BENCHMARK_MODEL` / `BENCH_MODEL` | Default model id for profiling scripts |

Defaults assume a local llama-server on `127.0.0.1:8080`. Do not commit machine-specific hosts or secrets; use env vars or a gitignored `.env`.

## What Alpha is / isn’t

- **Is:** a deterministic scenario runner + graders + `alpha.report.v1` / qualification artifacts for self-hosted open-weight models.
- **Isn’t:** a frontier-model leaderboard, a hosted eval SaaS, or a place for one-off scratch experiments.

## Documentation

- [`AGENTS.md`](AGENTS.md): harness invariants for automated agents
- [`CONVENTIONS.md`](CONVENTIONS.md): disposable vs permanent output
- [`.cursor/RULES_USAGE.md`](.cursor/RULES_USAGE.md): Composer Shrek PR review (no paid-API / GHA LLM reviewer)

## Campaign evidence

Alpha is the **mechanism** (runner, graders, `qualify`). Published campaign reports, shipping qualification snapshots, and lab-owned scenarios live in **[alpha-lab](https://github.com/bstruong/alpha-lab)**. After a graded run:

```bash
bin/alpha qualify --run <run_id>
# Copy qualifications/*.json and sanitized reports into alpha-lab when publishing.
```

## Related repositories

- [alpha-lab](https://github.com/bstruong/alpha-lab): sanitized campaign artifacts and lab scenarios
- [FRIDAY](https://github.com/bstruong/friday): productivity chat + Sapphire ops evals (stripped from Alpha)
- [friday-labs](https://github.com/bstruong/friday-labs): FRIDAY campaign evidence
- [homelab-k3s](https://github.com/bstruong/homelab-k3s): optional JARVIS wake/lease (`scripts/jarvis-*.sh`)

## License

[MIT](LICENSE)
