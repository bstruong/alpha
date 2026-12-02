# web-react-ts — Alpha Vite React (TypeScript) library

Base app for `react-coding-ts`. Parallel to `web-react` (JS/JSX); same Vite + React 19
stack with TypeScript / TSX and Vitest / React Testing Library.

## Why a separate library

The JS suite stays intact under `scenarios/web-react/`. TypeScript needs its own
`tsconfig`, `.tsx` sources, and (usually) a distinct baked `node_modules` tree
that includes `typescript`.

## Product grading

- Base suite: `bin/rails test` → `npm test` (Vitest smoke under `src/**/*.test.tsx`).
- Task verifiers: `verification_test.rb` shells out to Vitest on
  `src/product/*.product.test.tsx` (excluded from the smoke suite).
- L4 `slice-note-board` spans `src/hooks/useNotes.ts` plus
  `NoteBoard.tsx` / `NoteList.tsx` (multi-file vertical slice).
- Source-only greps are not enough; RTL asserts rendered behavior.

The `bin/rails` shim exists so the existing MinitestFile grader works **without**
grader-core changes (`test` runs Vitest; `db:prepare` deletes any
developer-copied `node_modules` before the seeded snapshot so Vitest caches
cannot trip `stable_except` drift).

## Local setup

```bash
cd scenarios/web-react-ts/library
npm ci
npm test
```

## alpha-runner bake

Node 22 is already on `alpha-runner`. Bake this app’s `npm ci` output separately
from the JS tree:

```dockerfile
ENV ALPHA_WEB_REACT_TS_NODE_MODULES=/usr/local/lib/alpha-web-react-ts/node_modules
COPY scenarios/web-react-ts/library/package.json \
     scenarios/web-react-ts/library/package-lock.json \
     /opt/alpha-build/web-react-ts/
RUN cd /opt/alpha-build/web-react-ts \
    && npm ci \
    && mkdir -p /usr/local/lib/alpha-web-react-ts \
    && cp -a node_modules /usr/local/lib/alpha-web-react-ts/node_modules
```

The shim copies `$ALPHA_WEB_REACT_TS_NODE_MODULES` into the sandbox on
`bin/rails test` when local `node_modules` is missing. Rebuild/push the runner
image and pin the new digest on the next Watchtower kick (homelab digest pin +
`FROM=react-ts` is a follow-up).
