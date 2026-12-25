#!/usr/bin/env bash
set -euo pipefail

source_dir=$1
version=$2
archive=$3
work_dir=$4

if [[ ! $version =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    echo "Expected a stable version tag, got: $version" >&2
    exit 1
fi

dist="pglinter-$version"
if [[ -e $archive || -e $work_dir/$dist ]]; then
    echo "Archive or distribution directory already exists" >&2
    exit 1
fi
mkdir -p "$work_dir"
git -C "$source_dir" archive --format=tar --prefix="$dist/" HEAD | tar -xf - -C "$work_dir"
cd "$work_dir/$dist"

if ! jq -e --arg version "$version" '
    .name == "pglinter" and .version == $version and
    .release_status == "stable" and
    .provides.pglinter.version == $version and
    .provides.pglinter.file == ("sql/pglinter--" + $version + ".sql")
' META.json >/dev/null; then
    echo "META.json does not describe the stable release $version" >&2
    exit 1
fi
if ! cargo_version=$(cargo metadata --locked --format-version 1 --no-deps |
    jq -er '.packages[] | select(.name == "pglinter") | .version'); then
    echo "Could not determine the pglinter Cargo version" >&2
    exit 1
fi
if [[ $cargo_version != "$version" ]]; then
    echo "Cargo version $cargo_version does not match tag $version" >&2
    exit 1
fi

CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$work_dir/build-target}" \
    cargo pgrx schema pg15 --release --cargo=--locked -o "sql/pglinter--$version.sql"
if [[ ! -s sql/pglinter--$version.sql ]]; then
    echo "Generated extension SQL is missing or empty" >&2
    exit 1
fi
cd "$work_dir"
zip -q -r "$archive" "$dist"
unzip -tq "$archive"
