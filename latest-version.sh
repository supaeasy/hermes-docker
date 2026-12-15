#!/usr/bin/env bash
# Prints the newest upstream release tag (vX.Y.Z) and its commit as version.env lines.
set -euo pipefail
refs=$(git ls-remote --tags https://github.com/Olivierleone/Hermes)
tag=$(grep -oE 'refs/tags/v[0-9]+\.[0-9]+\.[0-9]+$' <<<"$refs" | sed 's#.*/##' | sort -V | tail -1)
[ -n "$tag" ] || { echo "no upstream version found" >&2; exit 1; }
# Annotated tags list the commit under "^{}", lightweight tags do not.
commit=$(awk -v t="refs/tags/$tag" '$2 == t {c = $1} $2 == t "^{}" {p = $1} END {print p ? p : c}' <<<"$refs")
echo "HERMES_VERSION=${tag#v}"
echo "HERMES_COMMIT=$commit"
