#!/usr/bin/env bash
# The lean-twoslash executable's exit status and output on whole files, for the cases the Lean
# tests cannot reach. Usage: scripts/test-cli.sh [LEAN_DIR] (default: lean), already built.
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit
command -v jq > /dev/null || { echo "scripts/test-cli.sh needs jq" >&2; exit 2; }
lean_dir=$(realpath "${1:-lean}")
mkdir -p .scratch
work=$(mktemp -d -p "$PWD/.scratch" cli.XXXXXX)
trap 'rm -rf "$work"' EXIT
failed=0

# check NAME STATUS JQ_CONDITION FILE: the exit status, then a condition on the annotation
# ("" when there must be none on stdout).
check() {
    local name=$1 want=$2 condition=$3 file=$4 status=0 ok=yes
    (cd "$lean_dir" && lake env .lake/build/bin/lean-twoslash "$file") > "$work/out" 2> "$work/err" || status=$?
    [[ $status == "$want" ]] || ok=no
    if [[ -z $condition ]]; then
        [[ ! -s $work/out && -s $work/err ]] || ok=no
    else
        jq -e "$condition" "$work/out" > /dev/null || ok=no
    fi
    if [[ $ok == yes ]]; then echo "ok   $name"; else
        echo "FAIL $name: exit $status (want $want)"; head -c 600 "$work/out" "$work/err"; failed=1
    fi
}

printf 'def a := 1\n' > "$work/good.lean"
printf 'import DoesNotExist\n' > "$work/import.lean"
printf 'def a := 1 -- \xff\n' > "$work/bytes.lean"
printf -- '-- 𝟙\r\ndef b : Nat := nope\r\n' > "$work/crlf.lean"

check "a file without errors" 0 '.diagnostics == [] and .hovers[0].name == "a"' "$work/good.lean"
check "an import that does not resolve is a diagnostic" 1 \
    '.diagnostics | length == 1 and .[0].severity == "error" and (.[0].text | contains("DoesNotExist"))' "$work/import.lean"
check "CRLF line ends: offsets into the code as given back" 1 \
    '.code == "-- 𝟙\ndef b : Nat := nope\n" and (.diagnostics | map([.start, .stop]) == [[21, 25]])' "$work/crlf.lean"
check "a file that is not UTF-8" 2 "" "$work/bytes.lean"
check "a directory" 2 "" "$work"
check "a file that does not exist" 2 "" "$work/none.lean"
exit "$failed"
