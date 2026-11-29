#!/bin/sh
set -eu

project=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
source=$project/tools/crates-io
package=$project/target/crates-io

case "$#" in
    0)
        version=$(sed -n 's/^version = "\(.*\)"$/\1/p' "$source/Cargo.toml.in")
        checksums=$source/SHA256SUMS
        ;;
    2)
        version=$1
        checksums=$2
        ;;
    *)
        printf 'Usage: %s [VERSION SHA256SUMS]\n' "$0" >&2
        exit 2
        ;;
esac
case "$version" in
    ''|*[!0-9A-Za-z.+-]*) printf 'Invalid crate version: %s\n' "$version" >&2; exit 2 ;;
esac
for target in aarch64-apple-darwin aarch64-unknown-linux-gnu x86_64-apple-darwin x86_64-unknown-linux-gnu; do
    asset=beg-$version-$target.tar.gz
    if ! awk -v asset="$asset" '
        $2 == asset {
            if (NF != 2 || length($1) != 64 || $1 ~ /[^0-9a-f]/) exit 1
            count++
        }
        END { if (count != 1) exit 1 }
    ' < "$checksums"; then
        printf 'Expected one valid checksum for %s in %s\n' "$asset" "$checksums" >&2
        exit 1
    fi
done

mkdir -p "$package/src"
sed "s/^version = \".*\"$/version = \"$version\"/" "$source/Cargo.toml.in" > "$package/Cargo.toml"
cp "$source/Cargo.lock" "$source/README.md" "$project/LICENSE" "$package/"
cp "$checksums" "$package/SHA256SUMS"
cp "$source/src/main.rs" "$package/src/"
printf '%s\n' "$package"
