---
title: The format
description: The JSON the extractor emits and the JS package reads.
---

# The format

An annotation is one flat JSON object. This is what `lean-twoslash` prints and `parseAnnotation` reads:

```json
{
  "formatVersion": 1,
  "lean": "4.36.0",
  "code": "theorem t (n : Nat) : n = n := rfl",
  "tokens": [{ "start": 0, "stop": 7, "kind": "keyword" }],
  "hovers": [
    {
      "start": 15,
      "stop": 18,
      "type": "Type",
      "name": "Nat",
      "doc": "The natural numbers, starting at zero.",
      "binder": false
    }
  ],
  "diagnostics": []
}
```

| Field | Holds |
| --- | --- |
| offsets | UTF-16 code units from the start of `code`, half-open: what JS strings index by |
| `tokens[].kind` | `keyword` (an atom starting with a letter), `symbol`, `literal`, `comment`, `docComment`; identifiers are not tokens |
| `hovers[]` | one per identifier as written, none overlapping: `type` as Lean prints it there, `name` the constant (empty for a local), `doc` the first paragraph of its docstring, `binder` for `intro n`, `fun x =>` |
| `diagnostics[]` | Lean's messages within the text: `start`, `stop`, `severity` (`error`, `warning`, `info`) and `text` |

`formatVersion` rises when a field changes meaning or goes away. New optional fields do not raise it. The Lean structures and the TypeScript types that mirror them change together.
