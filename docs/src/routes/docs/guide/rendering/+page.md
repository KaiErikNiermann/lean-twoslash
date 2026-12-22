---
title: Rendering
description: Draw an annotation as DOM nodes, an HTML string or Shiki output, in your own colours.
---

# Rendering

Every renderer starts from a checked annotation. `parseAnnotation` takes parsed JSON and returns it typed, or throws an `AnnotationError` naming the field that is wrong:

```ts
declare const text: string;
// ---cut---
import { AnnotationError, parseAnnotation } from "lean-twoslash";

try {
  const annotation = parseAnnotation(JSON.parse(text));
  console.log(annotation.lean, annotation.diagnostics.length);
} catch (error) {
  if (!(error instanceof AnnotationError)) throw error;
  console.error(error.message);
}
```

## As DOM nodes

`renderDom` returns a `<code class="lt-code">` built from text nodes, so nothing Lean printed is read as markup:

```ts
import type { Annotation } from "lean-twoslash";
declare const annotation: Annotation;
// ---cut---
import { renderDom } from "lean-twoslash";

const code = renderDom(annotation, { title: true });
document.querySelector("#lean")?.append(code);
```

With `title`, each identifier carries its type in a native tooltip. Leave it out to draw your own.

## As a string

`renderHtml` gives the same markup escaped, for pages built ahead of time. With `popups`, each identifier holds its hover as a child element that the stylesheet shows on hover and focus.

A popup sits under its line, starts at the block's left edge and is no wider than the block. A container that scrolls (`overflow: auto`) cuts off a popup that reaches past it, so either let the code wrap with `white-space: pre-wrap` on `.lt-code`, or leave room below.

## The markup

| On | Holds |
| --- | --- |
| `.lt-keyword`, `.lt-symbol`, `.lt-literal`, `.lt-comment`, `.lt-doc` | tokens |
| `.lt-ident` | an identifier with a hover |
| `data-lt-role` | `constant`, `local` or `binder` |
| `data-lt-type` | its type, as Lean printed it |
| `data-lt-name`, `data-lt-doc` | the constant it names and its docstring; absent for a local |
| `data-lt-diagnostic` | `error`, `warning` or `info`, on any run under a message |

Identifiers are focusable, so a tooltip of your own should answer to focus as well as hover. The [styled example](/docs/examples/styled) reads these attributes into a panel.

## Colours

The stylesheet sits in the `lean-twoslash` cascade layer, so your unlayered rules win without extra specificity. Rebind its inputs on `.lt-code`:

```css
.lt-code {
  --lt-keyword: var(--my-accent);
  --lt-constant: var(--my-link);
  --lt-popup-bg: var(--my-surface);
}
```

The others are `--lt-symbol`, `--lt-literal`, `--lt-comment`, `--lt-local`, `--lt-binder`, `--lt-error`, `--lt-warning`, `--lt-info`, `--lt-popup-fg` and `--lt-popup-border`.

## With Shiki

`toTwoslash` turns an annotation into twoslash-protocol nodes, so `@shikijs/twoslash` can draw it with Shiki's Lean grammar and its own popups:

```ts
import type { Annotation } from "lean-twoslash";
declare const annotation: Annotation;
// ---cut---
import { createTransformerFactory, rendererRich } from "@shikijs/twoslash";
import { toTwoslash } from "lean-twoslash";
import { codeToHtml } from "shiki";

const transformer = createTransformerFactory(
  () => toTwoslash(annotation),
  rendererRich(),
)({ explicitTrigger: false, langs: ["lean"] });

const html = await codeToHtml(annotation.code, {
  lang: "lean",
  theme: "github-light",
  transformers: [transformer],
});
```

Include `@shikijs/twoslash/style-rich.css` on the page. Token colours then come from Shiki's grammar, and only the hovers and messages from Lean.

## Your own renderer

`segments(annotation)` gives the runs both built-in renderers draw from: the code cut into pieces, each with the token kind or hover it lies under and the worst message over it.
