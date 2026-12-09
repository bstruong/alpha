# Rails + React tooling for Pi (landing)

Pi coding agent only (`read`/`write`/`edit`/`bash`). Graded runs stay on Watchtower. No LLM judges.

## Locked decisions

- Contract-file bridge across split `web-rails` and `web-react(-ts)` libraries
- `./bin/ai-dev` vendored into each library with hash-pinned `skills/` slice (no Isolation RO bind)
- Minitest v1; `verify` framework-detecting for later RSpec
- Plain `render json:` with `only:` / `as_json` (no serializer gems)
- Cuprite-first `--browser` on Rails; no Pythagoras
- `--max-bytes 12000`, failures-first verify output
- `ai-dev` optional in graded scenarios
- Stack after Qwen 4 engine PR; extend plan-first `SYSTEM.md` here

## Canonical skill

`skills/rails-react-skill/` is the source of truth. Libraries copy `bin/ai-dev` and a skill slice; `skills/.ai-dev-pin.json` records hashes for drift checks.

## CLI (summary)

```text
./bin/ai-dev [--app DIR] [--format text|json] [--max-bytes 12000] [--dry-run] <cmd>
```

Exit: `0` ok, `1` verify fail, `2` usage, `3` missing env, `4` timeout/sandbox.

Commands (phased): `rails:scaffold`, `react:scaffold`, `introspect`, `verify`, `doctor`.

## Phases

1.1 Docs + skill stub (this PR)  
1.2 Introspect + dry-run scaffold  
1.3 SYSTEM.md ai-dev pointers  
1.4 Mutating Rails scaffold + verify  
1.5 React scaffold + types  
1.6 Cuprite `--browser`
