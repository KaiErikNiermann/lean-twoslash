# lean-twoslash

Lean source annotated by Lean itself (tokens, hover types, docstrings, messages) for web pages. Lean extractor in `lean/`, TS package in `js/`.

## Backlog

- The board is in `backlog/` (gitignored, local planning), served on port 6443.
- Use the `backlog` skill to read and change it, and `/task-bl` for requested changes; check the board before starting work and keep it current.
- Serve it with `just board` (LAN, prints a `?token=` URL) or `just board 6443 127.0.0.1` (local only); `BACKLOG_BROWSER_TOKEN` keeps the token across restarts.
- `LOG.md` keeps measurements and decisions; the board keeps what is to be done.

## Rules

- The format lives in two places that must agree: `lean/LeanTwoslash/Schema.lean` and `js/src/annotation.ts`. Change both in one commit; bump `formatVersion` in both when a field changes meaning or goes away.
- After a change to the extractor, `just fixture` and check the diff of `js/test/fixtures/fixture.json`; `just check-lean` fails when it or the docs examples are out of date.
- The version is written in several files: only `scripts/sync-version.sh` changes it (`just release` calls it).
- `from` and `to` are keywords in Lean v4.36.0: not parameter names.
- The JS package pins TypeScript 6: typescript-eslint 8.76 refuses TS 7.0.
- Users: local-symlab (`web/vendor/`) and lean-cat-vis (port planned on its board).
