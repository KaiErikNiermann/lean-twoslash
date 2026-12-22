---
title: Basic example
description: The package's stylesheet and popups, with nothing added.
---

<script lang="ts">
  import BasicDemo from '#lib/demos/BasicDemo.svelte';
</script>

# Basic example

This is what `renderHtml` with `popups` looks like with the package's stylesheet and nothing else. Hover an identifier, or move to it with Tab.

<BasicDemo />

The annotation is the output of `lake env lean-twoslash Basic.lean`. The whole component is:

```svelte
<script lang="ts">
  import {parseAnnotation, renderHtml} from 'lean-twoslash';
  import 'lean-twoslash/lean-twoslash.css';

  import annotation from './Basic.json';

  const html = renderHtml(parseAnnotation(annotation), {popups: true});
</script>

<pre>{@html html}</pre>
```

Beyond that, this page only gives the block a frame and lets long lines wrap, so a popup is never cut off.
