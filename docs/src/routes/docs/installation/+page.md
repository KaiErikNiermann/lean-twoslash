---
title: Installation
description: Required versions, and how to add the Lean library and the JS package.
---

<script lang="ts">
  import Note from '#lib/components/Note.svelte';
</script>

# Installation

lean-twoslash has two halves. The extractor is a Lean library and executable that runs where your Lean code builds, and the `lean-twoslash` JS package draws what it emits. They share only a JSON format, so you can install either one alone.

<Note>

Neither half is published to a registry yet. Both are installed from a checkout of the repository.

</Note>

## Requirements

| Needed | Version | For |
| --- | --- | --- |
| Lean | 4.27.0 or later, installed through [elan](https://github.com/leanprover/elan) | the extractor |
| Node | 20 or later | the JS package in a build script or a server |
| Browsers | Chrome and Edge 123, Firefox 120, Safari 17.5 | the stylesheet's colours (`light-dark()`) |
| `twoslash-protocol` | 0.3.9 or a later 0.3 | installed with the JS package |
| Shiki, `@shikijs/twoslash` | 4.x | optional, only to [draw with Shiki](/docs/guide/rendering#with-shiki) |

The extractor needs no Lake packages: no Mathlib, no Batteries. The script alone, without the stylesheet, runs from Chrome 110, Firefox 115 and Safari 16.

### Lean versions tested

Each of these built the library and the executable, passed the Lean tests and gave the same annotation of the test fixture, on Linux x86_64:

| Lean | Result |
| --- | --- |
| 4.38.0-rc2 | works |
| 4.37.0, 4.37.1 | works |
| 4.36.0 | works; the version the package is developed on |
| 4.30.0, 4.31.0, 4.32.0, 4.34.0, 4.35.0 | works |
| 4.27.0, 4.28.0, 4.29.0, 4.33.1 | works |
| 4.26.0 | does not build (`String.trimAscii` is missing) |

Before Lean 4.36 a doc comment and its closing `-/` come out as one `docComment` token instead of two. It draws the same.

In a checkout, `just test-lean-versions 4.27.0 4.38.0-rc2` repeats the test for the versions you name.

## The extractor

Add the `lean` directory of the checkout to your `lakefile.toml`:

```toml
[[require]]
name = "leantwoslash"
path = "../lean-twoslash/lean"
```

It builds with your project's toolchain, not with its own. Build the executable once:

```bash
lake build lean-twoslash
```

## The JS package

Pack it from the checkout into your project's `vendor/` directory, then add the tarball:

```bash
just vendor ../your-project           # run in the lean-twoslash checkout
pnpm add ./vendor/lean-twoslash-0.1.0.tgz   # run in your project
```

`just vendor` needs the checkout's own dependencies, which `just setup` installs.

## Next

The [quickstart](/docs/quickstart) takes a Lean file to a page.
