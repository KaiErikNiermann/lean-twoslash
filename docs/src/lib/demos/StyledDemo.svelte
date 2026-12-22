<!--
  The same renderer in the site's colours: types in a panel below the code,
  read from the data attributes, and Lean's messages listed under it.
-->
<script lang="ts">
  import {parseAnnotation, renderHtml} from 'lean-twoslash';
  import 'lean-twoslash/lean-twoslash.css';

  import annotation from '#lib/examples/Tour.json';

  const tour = parseAnnotation(annotation);
  const html = renderHtml(tour);

  let shown: {head: string; doc: string} | undefined = $state();

  function show(event: Event) {
    if (!(event.target instanceof HTMLElement)) return;
    const {ltName, ltType, ltDoc = ''} = event.target.dataset;
    if (ltType === undefined) return;
    const name = ltName ?? event.target.textContent ?? '';
    shown = {head: `${name} : ${ltType}`, doc: ltDoc};
  }
</script>

<figure
  class="lean-card flex flex-col overflow-hidden rounded-md border border-edge"
>
  <figcaption class="bg-raised px-4 py-2 font-mono text-xs text-ink-dim">
    Tour.lean · Lean {tour.lean}
  </figcaption>
  <div
    role="group"
    aria-label="Annotated Lean source"
    class="bg-code-bg px-4 py-3 text-sm"
    onpointerover={show}
    onfocusin={show}
  >
    <!-- eslint-disable-next-line svelte/no-at-html-tags -- renderHtml escapes every piece of text -->
    <pre>{@html html}</pre>
  </div>
  <!-- A fixed height, so the page does not move as the type changes. -->
  <div class="panel flex flex-col gap-1 overflow-auto bg-raised px-4 py-3">
    {#if shown}
      <code class="text-sm whitespace-pre-wrap">{shown.head}</code>
      <span class="text-sm text-ink-dim">{shown.doc}</span>
    {:else}
      <span class="text-sm text-ink-dim">Point at a name to see its type.</span>
    {/if}
  </div>
</figure>

<ul class="messages" aria-label="Lean's messages">
  {#each tour.diagnostics as d (d.start)}
    <li
      class="flex flex-col gap-1 rounded-md px-4 py-3 text-sm {d.severity ===
      'error'
        ? 'bg-danger-soft'
        : 'bg-warn-soft'}"
    >
      <span class="font-ui font-semibold">
        {d.severity} at <code>{tour.code.slice(d.start, d.stop)}</code>
      </span>
      <span class="whitespace-pre-wrap">{d.text}</span>
    </li>
  {/each}
</ul>

<style>
  .lean-card :global(.lt-code) {
    --lt-keyword: var(--color-accent);
    --lt-symbol: var(--color-ink-dim);
    --lt-literal: var(--color-warn);
    --lt-comment: var(--color-ink-dim);
    --lt-constant: var(--color-ink);
    --lt-binder: var(--color-accent);
    --lt-error: var(--color-danger);
    --lt-warning: var(--color-warn);

    padding: 0;
    background: none;
    font-size: inherit;
    white-space: pre-wrap;
  }

  .panel {
    block-size: var(--panel-height);
  }

  /* The list keeps its items flush, unlike a prose list. */
  ul.messages {
    padding-inline-start: 0;
    list-style: none;
  }
</style>
