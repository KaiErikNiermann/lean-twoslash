---
title: Contributing
description: Set up a checkout, and the checks it has to pass.
---

# Contributing

The extractor is in `lean/`, the JS package in `js/` and this site in `docs/`. You need [elan](https://github.com/leanprover/elan), pnpm, Poetry (for the site's lint) and [just](https://just.systems/).

```bash
just setup   # JS dependencies, and semgrep for the site's lint
just check   # everything the pre-push hook runs
just docs    # this site, with live reload on port 5181
```

| Recipe | Does |
| --- | --- |
| `just test-lean` | builds the Lean tests (`#guard` and `#guard_msgs` files) |
| `just test-lean-versions 4.27.0` | builds and tests under other toolchains |
| `just fixture` | regenerates the JS tests' fixture from `examples/Fixture.lean` |
| `just docs-examples` | regenerates the annotations of this site's examples |
| `just docs-check` | type-checks, lints and builds this site |

The TypeScript snippets on this site are compiled against the package when the site is built, so a renamed export fails the build.
