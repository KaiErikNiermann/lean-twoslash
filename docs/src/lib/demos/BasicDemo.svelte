<!-- renderHtml with popups and the package's stylesheet, framed. -->
<script lang="ts">
  import {parseAnnotation, renderHtml} from 'lean-twoslash';
  import 'lean-twoslash/lean-twoslash.css';

  import annotation from '#lib/examples/Basic.json';

  const html = renderHtml(parseAnnotation(annotation), {popups: true});
</script>

<!-- eslint-disable svelte/no-at-html-tags -- renderHtml escapes every piece of text -->
<pre
  class="lean-frame rounded-md border border-edge bg-code-bg px-4 py-3 text-sm">{@html html}</pre>

<!-- eslint-enable svelte/no-at-html-tags -->

<style>
  /* The page's chip style for inline code does not apply to a whole block. */
  .lean-frame :global(.lt-code) {
    padding: 0;
    background: none;
    font-size: inherit;
    white-space: pre-wrap;
  }
</style>
