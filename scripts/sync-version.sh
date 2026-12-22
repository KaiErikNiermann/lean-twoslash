#!/usr/bin/env bash
# Every place the version is written, kept equal to js/package.json's.
# Usage: scripts/sync-version.sh VERSION writes it everywhere; scripts/sync-version.sh --check
# fails on a place that has another one.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
[[ $# == 1 ]] || { echo "usage: scripts/sync-version.sh VERSION | --check" >&2; exit 2; }
semver='[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]*[0-9A-Za-z])?'
tarball="s/(lean-twoslash-)$semver(\\.tgz)/\\1@\\3/"
# FILE, a tab, and the sed -E substitution that writes the version there as `@`.
places=(
    $'js/package.json\t'"s/^(  \"version\": \")$semver/\\1@/"
    $'lean/lakefile.toml\t'"s/^(version = \")$semver/\\1@/"
    $'lean/Main.lean\t'"s/(lean-twoslash )$semver( \\(format)/\\1@\\3/"
    $'docs/src/lib/site.json\t'"$tarball"
    $'docs/src/routes/docs/installation/+page.md\t'"$tarball"
    $'.copier-answers.docs.yml\t'"$tarball"
)
check=no version=$1
if [[ $1 == --check ]]; then
    check=yes
    version=$(sed -nE "s/^  \"version\": \"($semver)\".*/\\1/p" js/package.json)
fi
[[ $version =~ ^$semver$ ]] || { echo "not a version X.Y.Z[-pre]: '$version'" >&2; exit 2; }
failed=0
for place in "${places[@]}"; do
    file=${place%%$'\t'*} rule=${place#*$'\t'}
    if [[ -z $(sed -nE "${rule/@/$version}p" "$file") ]]; then
        echo "$file: no version found where it is expected" >&2; failed=1
    elif [[ $check == no ]]; then
        sed -i -E "${rule/@/$version}" "$file"
    elif ! diff "$file" <(sed -E "${rule/@/$version}" "$file") >&2; then
        echo "$file: not at $version" >&2; failed=1
    fi
done
exit "$failed"
