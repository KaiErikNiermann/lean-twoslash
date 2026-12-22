set shell := ["bash", "-eu", "-o", "pipefail", "-c"]

default:
    @just --list

import 'docs/docs.just'

# --- Development setup ---

# Install the JS package's and the docs site's dependencies, and the docs lint's semgrep
setup: && docs-lint-venv
    pnpm install --frozen-lockfile

# --- Lean ---

# Build the extractor library and the lean-twoslash executable
build-lean:
    cd lean && lake build LeanTwoslash lean-twoslash

# Build and check the Lean tests (#guard and #guard_msgs files under lean/Tests)
test-lean:
    cd lean && lake build Tests

# Build and test the extractor under other toolchains, e.g. just test-lean-versions 4.27.0 4.37.1
test-lean-versions +versions:
    scripts/lean-versions.sh {{ versions }}

# Annotate the docs site's examples (Tour.lean has an error on purpose, so exit 1 is expected)
docs-examples: build-lean
    for name in Basic Tour; do (cd lean && lake env .lake/build/bin/lean-twoslash "../examples/$name.lean") > "docs/src/lib/examples/$name.json" || [[ $? == 1 ]]; done

# Fail when the committed example annotations are not what the extractor gives now
docs-examples-check: docs-examples
    git diff --exit-code -- docs/src/lib/examples

# Print the annotation of a Lean file as JSON
annotate file:
    cd lean && lake env .lake/build/bin/lean-twoslash "$(realpath "{{ file }}")"

# Regenerate the JS tests' fixture from examples/Fixture.lean (exits 1: the file has an error on purpose)
fixture: build-lean
    cd lean && lake env .lake/build/bin/lean-twoslash ../examples/Fixture.lean > ../js/test/fixtures/fixture.json || [[ $? == 1 ]]

# --- JS ---

# Build js/dist
build-js:
    pnpm --dir js build

# Run the JS tests
test-js:
    pnpm --dir js test

# Typecheck, lint and format-check the JS package
lint-js:
    pnpm --dir js typecheck
    pnpm --dir js lint

# --- Combined ---

# Everything the pre-push hook runs
check: test-lean lint-js test-js docs-examples-check docs-check

# --- Distribution ---

# Pack the JS package into dist/ and copy it into PROJECT/vendor/ (then depend on file:vendor/<tarball>)
vendor project: build-js
    mkdir -p dist "{{ project }}/vendor"
    pnpm --dir js pack --pack-destination "$PWD/dist"
    cp "$(ls -t dist/lean-twoslash-*.tgz | head -n 1)" "{{ project }}/vendor/"

# --- Backlog board ---
#
# Tasks live in backlog/ (gitignored: local planning, not shared). The board is a fork of Backlog.md
# that adds a Graph view; it serves this project on port 6443 so it can run beside other projects'
# boards on the default 6420.

# Checkout of the Backlog.md fork that adds a Graph view to the web board (override: BACKLOG_BOARD_DIR)
board_dir := env("BACKLOG_BOARD_DIR", home_directory() / "Projects/ext-projects/Backlog.md")

# Build the board fork (needs bun 1.4.4); run again after pulling or editing the fork
board-build:
    cd {{ board_dir }} && bun install --frozen-lockfile --ignore-scripts && bun scripts/build.ts

# Open this project's Backlog board (LAN host + printed ?token= URL; `just board 6443 127.0.0.1` stays local)
board port="6443" host=env("BACKLOG_BOARD_HOST", ""):
    #!/usr/bin/env bash
    set -euo pipefail
    # On a non-loopback address the server refuses every request without a session token: open the
    # `?token=` URL it prints once per browser (it sets a cookie), or send `Authorization: Bearer
    # <token>`. The token is random per start; BACKLOG_BROWSER_TOKEN (16+ characters) keeps it across
    # restarts. Anyone who holds it can edit tasks, so treat the URL as a password.
    test -x {{ board_dir }}/dist/backlog || { echo "no build in {{ board_dir }}: run just board-build (or set BACKLOG_BOARD_DIR)" >&2; exit 1; }
    test -f backlog/config.yml || { echo "no backlog/ here: run {{ board_dir }}/dist/backlog init" >&2; exit 1; }
    host={{ quote(host) }}
    if [ -z "$host" ]; then
        # The source address of the default route, i.e. this machine's LAN address.
        host=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for (i = 1; i < NF; i++) if ($i == "src") { print $(i + 1); exit }}' || true)
        host=${host:-127.0.0.1}
    fi
    echo "board on http://$host:{{ port }} (open the ?token= URL printed below unless the host is 127.0.0.1)" >&2
    exec {{ board_dir }}/dist/backlog browser --port {{ port }} --host "$host" --no-open
