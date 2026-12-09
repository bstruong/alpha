---
skill: rails-react-skill
id: references/cli-cheatsheet.md
inject: on-demand
what: "ai-dev command list"
how_to_use: "Read after plan-first. Run listed commands; do not paste into code."
token_budget: small
---

# ai-dev cheatsheet

```bash
./bin/ai-dev doctor
./bin/ai-dev introspect schema --table notes
./bin/ai-dev introspect routes --grep note
./bin/ai-dev rails:scaffold Note title:string tag:string --json --dry-run
./bin/ai-dev react:scaffold NoteList --ts --contract contracts/note.json --dry-run
./bin/ai-dev verify
./bin/ai-dev verify --browser
```
