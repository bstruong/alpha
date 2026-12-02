# web-react — Alpha Vite React (JavaScript) library

Base app for `react-coding`. **Not** bolted onto importmap `web-rails`; this is a
standalone Vite + React 19 (JSX) app graded with Vitest / React Testing Library.

## Why a separate library

`scenarios/web-rails` is Rails 8 + importmap + Stimulus. It has no JSX pipeline.
React component tasks need Vite (or equivalent). See the React capability bet plan.

## Product grading

- Base suite: `bin/rails test` → `npm test` (Vitest smoke under `src/**/*.test.jsx`).
- Task verifiers: `verification_test.rb` shells out to Vitest on
  `src/product/*.product.test.jsx` (excluded from the smoke suite).
- L4 `slice-note-board` spans `src/hooks/useNotes.js` plus
  `NoteBoard.jsx` / `NoteList.jsx` (multi-file vertical slice).
- Source-only greps are not enough; RTL asserts rendered behavior.

The `bin/rails` shim exists so the existing MinitestFile grader works **without**
grader-core changes (`test` runs Vitest; `db:prepare` deletes any
developer-copied `node_modules` before the seeded snapshot so Vitest caches
cannot trip `stable_except` drift).

## Local setup

```bash
cd scenarios/web-react/library
npm ci
npm test
```

## alpha-runner bake

Node 22 is already on `alpha-runner`. Bake this app’s `npm ci` output so graded
Jobs do not need registry egress:

```dockerfile
ENV ALPHA_WEB_REACT_NODE_MODULES=/usr/local/lib/alpha-web-react/node_modules
COPY scenarios/web-react/library/package.json \
     scenarios/web-react/library/package-lock.json \
     /opt/alpha-build/web-react/
RUN cd /opt/alpha-build/web-react \
    && npm ci \
    && mkdir -p /usr/local/lib/alpha-web-react \
    && cp -a node_modules /usr/local/lib/alpha-web-react/node_modules
```

The shim copies `$ALPHA_WEB_REACT_NODE_MODULES` into the sandbox on `bin/rails test`
when local `node_modules` is missing. Rebuild/push the runner image and pin the
new digest on the next Watchtower kick (homelab digest pin may be a follow-up PR).
