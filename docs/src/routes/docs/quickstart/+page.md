---
title: Quickstart
description: From a Lean file to highlighted code with hover types.
---

# Quickstart

This takes one Lean file to a block of highlighted code whose identifiers show their types. It assumes both halves are [installed](/docs/installation).

## 1. Write some Lean

```lean
/-- Twice `n`. -/
def double (n : Nat) : Nat := n + n

theorem double_eq (n : Nat) : double n = 2 * n := by
  unfold double
  omega
```

## 2. Annotate it

```bash
lake env lean-twoslash Double.lean > double.json
```

The executable elaborates the file and prints one JSON object with its tokens, hovers and messages. It exits with 1 when the file has errors, and still prints the annotation.

## 3. Draw it

In a build script, render the annotation to an HTML string. With `popups`, each type shows on hover and keyboard focus without any script on the page:

```ts
import { readFileSync, writeFileSync } from "node:fs";
import { parseAnnotation, renderHtml } from "lean-twoslash";

const annotation = parseAnnotation(JSON.parse(readFileSync("double.json", "utf8")));
writeFileSync("double.html", `<pre>${renderHtml(annotation, { popups: true })}</pre>`);
```

Include `lean-twoslash/lean-twoslash.css` on the page. Its colours follow the page's `color-scheme`, so set `color-scheme: light dark` to get the dark ones for readers who prefer them.

The result is the [basic example](/docs/examples/basic).

## Next

- [Annotating Lean](/docs/guide/annotating): the executable and the `#twoslash` command.
- [Rendering](/docs/guide/rendering): the DOM and Shiki renderers, and your own colours.
