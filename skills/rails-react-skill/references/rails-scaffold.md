---
skill: rails-react-skill
id: references/rails-scaffold.md
inject: on-demand
what: "One rails:scaffold example"
how_to_use: "Read after plan-first. One example only."
token_budget: small
---

# rails:scaffold (one example)

```bash
./bin/ai-dev rails:scaffold Note title:string tag:string --actions index,create --json --dry-run
```

Emits model/migration/controller/routes plan plus `contracts/note.json`. JSON uses plain `render json:` / `as_json(only:)`.
