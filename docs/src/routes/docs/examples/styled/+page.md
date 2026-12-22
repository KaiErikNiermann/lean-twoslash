---
title: Styled example
description: A page's own colours, a type panel and the messages, from the data attributes.
---

<script lang="ts">
  import StyledDemo from '#lib/demos/StyledDemo.svelte';
</script>

# Styled example

The same renderer, dressed by the page: the colours are this site's tokens, the types appear in a panel instead of popups, and Lean's messages are listed underneath. Hover or Tab to an identifier.

<StyledDemo />

## The colours

Rebind the stylesheet's inputs on `.lt-code` to your own tokens:

```css
.lt-code {
  --lt-keyword: var(--color-accent);
  --lt-symbol: var(--color-ink-dim);
  --lt-constant: var(--color-ink);
  --lt-binder: var(--color-accent);
  --lt-warning: var(--color-warn);
  --lt-error: var(--color-danger);
}
```

## The panel

`renderHtml` without `popups` leaves each hover in data attributes. One listener on the block reads them for whichever identifier has the pointer or the focus:

```ts
interface Shown {
  readonly head: string;
  readonly doc: string;
}

function shownFor(target: EventTarget | null): Shown | undefined {
  if (!(target instanceof HTMLElement)) return undefined;
  const { ltName, ltType, ltDoc = "" } = target.dataset;
  if (ltType === undefined) return undefined;
  return { head: `${ltName ?? target.textContent} : ${ltType}`, doc: ltDoc };
}
```

The messages come from the annotation's `diagnostics`; the code under each one is `code.slice(start, stop)`.
