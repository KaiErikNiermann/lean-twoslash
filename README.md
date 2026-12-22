# lean-twoslash

Lean source annotated by Lean itself, for web pages: every token's kind, every identifier's type, the constant it names with its docstring, and the messages, with offsets a browser can slice by. In the spirit of [twoslash](https://twoslash.netlify.app/): one format, a backend that asks the compiler, one renderer.

- `lean/`: the extractor, a Lean library and executable (Lean v4.36.0).
- `js/`: the `lean-twoslash` TS package: reads the format, renders highlighted code with hover types as DOM or HTML, or hands twoslash-protocol nodes to Shiki.
- `docs/`: the documentation site (`just docs`): installation, quickstart, guide, examples, API reference, and [why this exists next to Verso and SubVerso](docs/src/routes/docs/motivation/+page.md).

The extractor needs Lean 4.27.0 or later (tested up to 4.38.0-rc2), and the package Node 20 or later.

## The format

```json
{
  "formatVersion": 1,
  "lean": "4.36.0",
  "code": "theorem t (n : Nat) : n = n := rfl",
  "tokens": [{ "start": 0, "stop": 7, "kind": "keyword" }],
  "hovers": [{ "start": 15, "stop": 18, "type": "Type", "name": "Nat", "doc": "The natural numbers, starting at zero.", "binder": false }],
  "diagnostics": [{ "start": 31, "stop": 34, "severity": "error", "text": "…" }]
}
```

| Field | Holds |
| --- | --- |
| offsets | UTF-16 code units from the start of `code`, half-open |
| `tokens[].kind` | `keyword` (an atom starting with a letter), `symbol`, `literal`, `comment`, `docComment`; identifiers are not tokens |
| `hovers[]` | one per identifier as written, none overlapping: `type` as Lean prints it there, `name` the constant (empty for a local), `doc` the first paragraph of its docstring, `binder` for `intro n`, `fun x =>` |
| `diagnostics[]` | Lean's messages within the text |

An identifier that failed to elaborate gets no hover; its error is a diagnostic.

## Getting an annotation

| Where | How |
| --- | --- |
| A file, ahead of time | `lake env lean-twoslash FILE.lean` prints the JSON of the whole file; exit 1 when it has errors, 2 when there is no annotation (a usage error, an unreadable file) |
| A running Lean (a REPL, an editor) | `import LeanTwoslash`, then `#twoslash <command>` logs the annotation of that command as an info message |

Both need the toolchain of `lean/lean-toolchain`. Elaborating Lean runs its code (`#eval`, macros), so annotate untrusted source only inside a sandbox.

## Drawing it

```ts
import { parseAnnotation, renderDom } from "lean-twoslash";
import "lean-twoslash/lean-twoslash.css";

const code = renderDom(parseAnnotation(JSON.parse(text)));
```

| Function | Gives |
| --- | --- |
| `parseAnnotation(json)` | the annotation, or an `AnnotationError` saying which field is wrong |
| `renderDom(ann, { title? })` | a `<code class="lt-code">` built from text nodes; identifiers are focusable spans with `data-lt-type`, `data-lt-name`, `data-lt-doc`, `data-lt-role` for the page's own tooltips |
| `renderHtml(ann, { popups? })` | the same as an escaped HTML string; with `popups`, each type shows on hover and focus without script |
| `toTwoslash(ann)` | `{ code, nodes }` for `@shikijs/twoslash`'s `createTransformerFactory`, with Shiki's Lean grammar for colours |
| `segments(ann)` | the runs both renderers draw from, for a renderer of your own |

`lean-twoslash.css` colours identifiers by what Lean says they are (constant, local, binder) and underlines diagnostics; it sits in the `lean-twoslash` cascade layer, and its `--lt-*` properties take a page's own colours.

## Development

`just setup` installs the dependencies; the checks also need elan, Poetry, `jq` and `shellcheck`. `just check` runs the linters, the Lean and JS tests, the checks that the committed annotations are what the extractor gives, and the docs site's checks; the pre-push hook and CI run it. `just fixture` regenerates the JS tests' fixture from `examples/Fixture.lean`. `just vendor PROJECT` packs the JS package into `PROJECT/vendor/` for a `file:` dependency. `just release minor` bumps the version, checks, tags and pushes; the tag's workflow drafts a GitHub release with the package tarball, and `just gh-release NOTES.md` publishes it.

## Licence

[MIT](LICENSE)
