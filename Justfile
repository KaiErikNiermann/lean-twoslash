set shell := ["bash", "-eu", "-o", "pipefail", "-c"]

# The repository on GitHub, named so gh never has to guess it.
repo := "KaiErikNiermann/lean-twoslash"

# List recipes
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

# Check the executable's exit status and output on whole files (scripts/test-cli.sh)
test-cli: build-lean
    scripts/test-cli.sh

# Build and test the extractor under other toolchains, e.g. just test-lean-versions 4.27.0 4.37.1
[positional-arguments]
test-lean-versions +versions:
    scripts/lean-versions.sh "$@"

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

# Fail when the committed JS fixture is not what the extractor gives now
fixture-check: fixture
    git diff --exit-code -- js/test/fixtures/fixture.json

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

# --- Whole repository ---

# Project semgrep rules (.semgrep/) over the JS sources, with the docs lint's semgrep (just setup)
semgrep:
    cd docs/.lint && EIO_BACKEND=posix poetry run semgrep --metrics=off --config ../../.semgrep/lean-twoslash.yml --error --quiet ../../js/src

# The project semgrep rules against their planted cases
semgrep-test:
    cd docs/.lint && EIO_BACKEND=posix poetry run semgrep --metrics=off --test --config ../../.semgrep/lean-twoslash.yml ../../.semgrep/lean-twoslash.ts

# Copy-paste check with jscpd (.jscpd.json: fails on any duplicate)
dup:
    pnpm exec jscpd

# Lint the shell scripts and the pre-push hook
lint-scripts:
    shellcheck scripts/*.sh .githooks/pre-push

# Fail when a file that states the version disagrees with js/package.json
version-check:
    scripts/sync-version.sh --check

# --- Combined ---

# The checks that take seconds, over the whole repository
check-lint: lint-js lint-scripts semgrep semgrep-test dup version-check

# The extractor: Lean tests, the executable, and the committed annotations against its output
check-lean: test-lean test-cli fixture-check docs-examples-check

# The JS package's tests and build
check-js: test-js build-js

# Everything the pre-push hook and CI run (CI adds test-lean-versions)
check: check-lint check-lean check-js docs-check

# --- Distribution ---

# Pack the JS package into dist/ and copy it into PROJECT/vendor/ (then depend on file:vendor/<tarball>)
vendor project: build-js
    mkdir -p dist "{{ project }}/vendor"
    pnpm --dir js pack --pack-destination "$PWD/dist"
    cp "$(ls -t dist/lean-twoslash-*.tgz | head -n 1)" "{{ project }}/vendor/"

# --- Versioning ---

# Show the current version
version:
    @just _version

# Internal: print the version from its source of truth
_version:
    @node -p "require('./js/package.json').version"

# Internal: write the version everywhere it lives
_sync-versions version:
    scripts/sync-version.sh "{{ version }}"

# Internal: strip an optional leading 'v' and validate X.Y.Z[-pre] (prints it)
_normalize-version version:
    #!/usr/bin/env bash
    set -euo pipefail
    v="{{ version }}"
    v="${v#v}"
    if [[ ! "$v" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
      echo "error: invalid version '{{ version }}', expected X.Y.Z (a leading v is allowed)" >&2
      exit 1
    fi
    printf '%s' "$v"

# Internal: the next version for a bump kind (major | minor | patch)
_bumped kind:
    #!/usr/bin/env bash
    set -euo pipefail
    IFS='.' read -r major minor patch <<< "$(just _version | cut -d- -f1)"
    case "{{ kind }}" in
      major) echo "$((major + 1)).0.0" ;;
      minor) echo "$major.$((minor + 1)).0" ;;
      patch) echo "$major.$minor.$((patch + 1))" ;;
      *) echo "error: bump kind must be major, minor or patch, not '{{ kind }}'" >&2; exit 1 ;;
    esac

# --- Release ---
#
# just release minor -> the tag's Release workflow checks it and drafts a GitHub
# release with the package tarball -> just gh-release NOTES.md publishes it.

# Bump (major | minor | patch), check, commit, tag, push; then `just gh-release NOTES.md`
release kind="patch":
    #!/usr/bin/env bash
    set -euo pipefail
    just _clean-tree
    just _release "$(just _bumped {{ kind }})"

# Release an exact version (same steps as `release`)
release-version version:
    #!/usr/bin/env bash
    set -euo pipefail
    just _clean-tree
    just _release "$(just _normalize-version {{ version }})"

# Internal: sync, check, commit, tag and push. On a failed check the bump stays in
# place: fix it and re-run `just _release X.Y.Z`, or `git checkout -- .` to drop it.
_release version:
    #!/usr/bin/env bash
    set -euo pipefail
    version="{{ version }}"
    just _sync-versions "$version"
    just check
    # _clean-tree ran first, so the version sync is the only tracked change.
    git add -u
    git commit -m "chore(release): $version"
    git tag "v$version"
    git push
    git push origin "v$version"
    echo "Tagged and pushed v$version. Next: just watch-release, then just gh-release NOTES.md"

# Internal: refuse to release from a tree with uncommitted changes
_clean-tree:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
      echo "error: commit or stash your changes first; a release commit holds only the version." >&2
      exit 1
    fi

# Watch the Release workflow of a tag (default: the current version) draft its release
watch-release tag="":
    #!/usr/bin/env bash
    set -euo pipefail
    tag="{{ tag }}"
    tag="${tag:-v$(just _version)}"
    # The run is found by its tag, never as "the latest run": other pushes share the list.
    run=""
    for _ in $(seq 1 30); do
      run=$(gh run list -R {{ repo }} --workflow release.yml --branch "$tag" -L 1 --json databaseId --jq '.[0].databaseId // empty')
      [ -n "$run" ] && break
      sleep 10
    done
    if [ -z "$run" ]; then echo "error: no Release run for $tag after 5 minutes" >&2; exit 1; fi
    gh run watch "$run" -R {{ repo }} --exit-status --interval 30
    gh release view "$tag" -R {{ repo }} --json isDraft,assets --jq '"draft: \(.isDraft), assets: \([.assets[].name] | join(", "))"'

# Publish the drafted GitHub release of the current version with notes from a file
gh-release notes:
    #!/usr/bin/env bash
    set -euo pipefail
    tag="v$(just _version)"
    gh release edit "$tag" -R {{ repo }} --title "$tag" --notes-file "{{ notes }}" --draft=false
    echo "Published $tag: https://github.com/{{ repo }}/releases/tag/$tag"

# Re-tag HEAD and re-run the Release workflow for an existing version
rerun version:
    #!/usr/bin/env bash
    set -euo pipefail
    version=$(just _normalize-version "{{ version }}")
    git push
    git tag -d "v$version" 2>/dev/null || true
    git push --delete origin "v$version" 2>/dev/null || true
    git tag "v$version"
    git push origin "v$version"
    echo "Re-triggered the Release workflow for v$version"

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
