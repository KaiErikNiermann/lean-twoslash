---
title: Why not Verso or SubVerso
description: Why this package exists next to Verso and SubVerso, and what it gives up.
---

# Why not Verso or SubVerso

lean-twoslash annotates Lean source with what Lean itself reports: token kinds, the type of every identifier, the constant it names with its docstring, and the messages. Verso, with its highlighter SubVerso, already does this for Lean documentation. This page records why this package exists anyway, and what it costs.

## The choice

| | lean-twoslash | SubVerso (as a library or `subverso-extract-mod`) | Verso's front-end |
| --- | --- | --- | --- |
| What it emits | tokens, hovers, messages: offsets into the text, one flat JSON object | a `Highlighted` tree with docstrings of every keyword and bracket, goal states, messages | HTML for Verso's own markup |
| Offsets | UTF-16 code units, what JS strings index by | tree structure, no offsets | — |
| Format status | versioned (`formatVersion`), mirrored by the TS types and checked on read | README: "the internal SubVerso JSON format … intended to be deserialized using the `FromJson Highlighted` instance from SubVerso" | — |
| Runs inside an existing Lean process | `#twoslash cmd` logs the annotation of one command, in a REPL or an editor | a library call over a frontend result | no |
| Page side | 4.2 kB gzipped JS, no dependencies but `twoslash-protocol`; the page picks its own tooltips | none: the page must read `Highlighted` itself | its JS and CSS, written against `.hl.lean` markup, with tippy.js and popper.js |
| Proof states and per-subterm types | not emitted | goal states emitted | yes |

## Costs, measured

- Output size: `examples/Fixture.lean` (424 bytes, a definition, a theorem by induction, two examples) gives 5,772 bytes of JSON, 1,347 gzipped (lean-twoslash 0.1.0, Lean v4.36.0, 2026-12-16).
- For comparison, a study of SubVerso on six category-theory theorems (SubVerso at `892d6dc`, Lean v4.35.0, 2026-12-12) measured 11-20 kB of JSON per theorem, of which about four fifths were docstrings of brackets, keywords, operators and delimiters. Those are the parts a page that wants types does not need. The two samples are not the same source, so the ratio is a rough one.
- Page side: `js/dist` is 12,301 bytes, 4,172 gzipped; the stylesheet 2,990 bytes.

## What lean-twoslash gives up

- **Goal states.** SubVerso records the proof state after each tactic; this package does not. A page that shows goals on hover needs SubVerso, or an extension here.
- **Docstrings of syntax.** Hovering `induction` or `∀` shows nothing here; in Verso it shows the syntax's documentation.
- **Upkeep against Lean.** The extractor uses `Lean.Elab` internals (info trees, `ContextInfo.runMetaM`, `LocalContext.auxDeclToFullName`) and is pinned to one toolchain at a time; SubVerso carries a compatibility layer across versions instead.

## Sources

- SubVerso at [`892d6dc`](https://github.com/leanprover/subverso/tree/892d6dc520270b5fb8c1291dd1b131e8c16255ed) (tag `verso-v4.35.0`): `Highlighted` at [`src/SubVerso/Highlighting/Highlighted.lean:389`](https://github.com/leanprover/subverso/blob/892d6dc520270b5fb8c1291dd1b131e8c16255ed/src/SubVerso/Highlighting/Highlighted.lean#L389); the export format at [`README.md:99`](https://github.com/leanprover/subverso/blob/892d6dc520270b5fb8c1291dd1b131e8c16255ed/README.md#L99).
- Verso at [`304b856`](https://github.com/leanprover/verso/tree/304b8561790c50222551c937ce02928df0d5b445) (tag `v4.35.0`): hover ids on tokens at [`src/verso/Verso/Code/Highlighted.lean:517`](https://github.com/leanprover/verso/blob/304b8561790c50222551c937ce02928df0d5b445/src/verso/Verso/Code/Highlighted.lean#L517), its tippy styles from line 807 of the same file.
- The hover pass and token pass started as the extractor of a Lean category-diagram viewer by the same author, and core Lean's own hover function (`Info.fmtHover?`, `Lean/Elab/InfoTree/Util.lean:339` in v4.36.0) is the model for what a hover holds.
