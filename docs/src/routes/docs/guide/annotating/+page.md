---
title: Annotating Lean
description: The executable for whole files, and the command for a running Lean.
---

<script lang="ts">
  import Note from '#lib/components/Note.svelte';
</script>

# Annotating Lean

There are two ways to get an annotation, depending on whether you have a file or a running Lean.

| You have | Use | You get |
| --- | --- | --- |
| a file, ahead of time | the `lean-twoslash` executable | the whole file, on stdout |
| a REPL or an editor | the `#twoslash` command | one command, as an info message |

<Note tone="warn">

Elaborating Lean runs its code (`#eval`, macros, initialisers of imports), so annotate source you do not trust only inside a sandbox.

</Note>

## A whole file

```bash
lake env lean-twoslash FILE.lean
```

Run it under `lake env`, so the file's imports resolve.

| Exit status | Meaning |
| --- | --- |
| 0 | the file elaborated without errors |
| 1 | it has errors; the annotation is still printed, with them in `diagnostics` |
| 2 | a usage error, such as a file that does not exist |

`--help` and `--version` print what they say.

## One command

`#twoslash` elaborates the command after it as if it stood alone, then logs the annotation of that command's own text:

```lean
import LeanTwoslash

#twoslash theorem double_eq (n : Nat) : n + n = 2 * n := by
  omega
```

The offsets count from the start of the command, not of the file. The command is elaborated once, so this costs no second run of its proof.

## What gets a hover

- Every identifier that elaborated to a term, including binders such as `intro n`.
- The field of a projection: `map` in `F.map`.
- A constant's hover carries the first paragraph of its docstring.

An identifier that failed to elaborate gets no hover, since Lean only knows what was expected there; its error is in `diagnostics`. Keywords and notation have no hover.
