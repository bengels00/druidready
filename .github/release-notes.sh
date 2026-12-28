#!/usr/bin/env bash
# Writes the changelog section of the current version to .release-notes.md.
# Fails if the TOC file, the changelog and the tag (first argument, optional) disagree.
# On GitHub, the version is also available to later steps as the output "version".
set -euo pipefail
cd "$(dirname "$0")/.."

version=$(tr -d '\r' < DruidReady.toc | sed -n 's/^## Version: *//p')
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "DruidReady.toc has the invalid version '$version'." >&2
    exit 1
fi
if [[ -n "${1:-}" && "$1" != "v$version" ]]; then
    echo "The tag is $1, but DruidReady.toc says $version." >&2
    exit 1
fi

tr -d '\r' < CHANGELOG.md | awk -v version="$version" '
    /^## / { found = ($2 == version); next }
    found && (started || NF) { started = 1; print }
' > .release-notes.md

if [[ ! -s .release-notes.md ]]; then
    echo "CHANGELOG.md has no entry for $version." >&2
    exit 1
fi

if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
    echo "version=$version" >> "$GITHUB_OUTPUT"
fi
