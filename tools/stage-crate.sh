#!/bin/sh
set -eu

project=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
source=$project/tools/crates-io
package=$project/target/crates-io
mkdir -p "$package/src"
cp "$source/Cargo.toml.in" "$package/Cargo.toml"
cp "$source/Cargo.lock" "$source/README.md" "$project/LICENSE" "$package/"
cp "$source/src/main.rs" "$package/src/"
printf '%s\n' "$package"
