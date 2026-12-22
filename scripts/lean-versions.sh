#!/usr/bin/env bash
# Build and test the extractor under other Lean toolchains than lean/lean-toolchain, each in a
# copy under .scratch/lean-versions/. A version passes when the library, the executable and the
# Lean tests build, and the annotation of examples/Fixture.lean equals the committed fixture
# (the "lean" version field aside, and a doc comment's text and its closing `-/` joined: before Lean 4.36 they are one token).
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit
[[ $# -gt 0 ]] || { echo "usage: scripts/lean-versions.sh VERSION... (e.g. 4.36.0)" >&2; exit 2; }
# Without jq both sides of the fixture comparison are empty, and equal.
command -v jq > /dev/null || { echo "scripts/lean-versions.sh needs jq" >&2; exit 2; }
root=$PWD/.scratch/lean-versions
# shellcheck disable=SC2016  # $t is jq's variable
normal='del(.lean) | .tokens |= reduce .[] as $t ([];
    if $t.kind == "docComment" and .[-1].kind == "docComment" then .[-1].stop = $t.stop else . + [$t] end)'
failed=0
for v in "$@"; do
    dir=$root/$v
    mkdir -p "$dir/lean" "$dir/examples"
    cp -R lean/LeanTwoslash lean/LeanTwoslash.lean lean/Main.lean lean/Tests lean/lakefile.toml lean/lake-manifest.json "$dir/lean/"
    cp examples/Fixture.lean "$dir/examples/"
    echo "leanprover/lean4:v$v" > "$dir/lean/lean-toolchain"
    if ! (cd "$dir/lean" && lake build LeanTwoslash lean-twoslash) > "$dir/build.log" 2>&1; then
        echo "$v: FAIL (build), see $dir/build.log"; failed=1; continue
    fi
    tests=ok
    scripts/test-cli.sh "$dir/lean" > "$dir/cli.log" 2>&1 || tests=FAIL
    (cd "$dir/lean" && lake build Tests) > "$dir/test.log" 2>&1 || tests=FAIL
    (cd "$dir/lean" && lake env .lake/build/bin/lean-twoslash ../examples/Fixture.lean) > "$dir/fixture.json"
    fixture=ok
    diff <(jq -S "$normal" js/test/fixtures/fixture.json) <(jq -S "$normal" "$dir/fixture.json") > "$dir/fixture.diff" 2>&1 || fixture=DIFFERS
    echo "$v: build ok, tests $tests, fixture $fixture"
    [[ $tests == ok && $fixture == ok ]] || failed=1
done
exit "$failed"
