# Cursor rules usage — Alpha code review

## 1. Size gate

```bash
./scripts/check-diff-size.sh
```

Must exit 0 (≤ 150 LOC vs default branch). If it fails, do not treat an automated review as `APPROVED`.

## 2. Ask Composer / Chat for review

Attach:

1. `@git diff main..HEAD` (or `master` if that is the default branch)
2. `@code-review.mdc`
3. One sentence stating the PR intent

Example:

> Intent: add diff-size gate + Cursor code-review rule for Alpha. Review with `@code-review.mdc` and `@git diff main..HEAD`.
