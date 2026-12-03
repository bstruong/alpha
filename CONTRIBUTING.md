# Contributing to Alpha

Thanks for considering a contribution. Alpha is a deterministic evaluation harness for self-hosted open-weight LLMs.

## Before you start

1. Read [`AGENTS.md`](AGENTS.md) for harness invariants (deterministic graders, sandbox isolation, inference config).
2. Read [`CONVENTIONS.md`](CONVENTIONS.md) for disposable vs permanent output.
3. Run the zero-model self-test so graders stay green without an inference endpoint:

```bash
mise install
bundle install
bin/alpha oracle --scenario qwen36-daily
bundle exec rake test
```

## What fits well

- New scenario tasks with deterministic graders (exit codes, Minitest/RSpec, AST, JSON schema).
- Harness fixes for the runner, sandbox, report schema, or CLI.
- Docs that clarify setup, grading, or campaign publication to [alpha-lab](https://github.com/bstruong/alpha-lab).

## What does not fit

- LLM-as-judge graders or scoring that depends on model opinion.
- Committing `results/`, local `qualifications/*.json`, or machine-specific hosts and secrets.
- Hardcoding LAN IPs or private hostnames in tracked code.

## Pull requests

- Keep the change focused: one concern per PR when practical.
- Include how you verified (oracle scenario, unit tests, or `bin/alpha doctor` plus a live endpoint).
- Prefer `mise exec --` for Ruby commands when documenting local steps.

## License

By contributing, you agree that your contributions are licensed under the [MIT License](LICENSE).
