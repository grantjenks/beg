#!/bin/sh
set -eu

if [ "$#" -ne 1 ]; then
    printf 'Usage: %s DIRECTORY\n' "$0" >&2
    exit 2
fi

destination=$1
project=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
version=$(sed -n 's/^codex-version = "\(.*\)"$/\1/p' "$project/Cargo.toml")

# Update these release asset checksums together with the Codex pin.
case "$(uname -s):$(uname -m)" in
    Darwin:arm64)
        target=aarch64-apple-darwin
        checksum=2d9f2d26dbd1528b3ab85ce16d4253ef1f1c120dabdc0faf4859f276dc8a8336
        ;;
    Darwin:x86_64)
        target=x86_64-apple-darwin
        checksum=cae7080299051e5fb3e4dfb6b3ed4d5ecffea16fa71f88db3ab214284f71cf3c
        ;;
    Linux:aarch64)
        target=aarch64-unknown-linux-musl
        checksum=29161c3ed52c8ddc9b77575fe755d36760b85207e944c8fe1970acc55ea1527b
        ;;
    Linux:x86_64)
        target=x86_64-unknown-linux-musl
        checksum=63de6c9b77265ddb4cd39d4ef81ddca0aa3ef4d31945f5901a668266aa2b5bd3
        ;;
    *)
        printf 'No code-mode host for %s %s\n' "$(uname -s)" "$(uname -m)" >&2
        exit 1
        ;;
esac

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' 0
trap 'exit 1' HUP INT TERM
asset=codex-code-mode-host-$target
archive=$scratch/$asset.tar.gz
curl --fail --silent --show-error --location --retry 3 --max-time 120 \
    --output "$archive" \
    "https://github.com/openai/codex/releases/download/rust-v$version/$asset.tar.gz"

if command -v sha256sum >/dev/null 2>&1; then
    actual=$(sha256sum < "$archive")
else
    actual=$(shasum -a 256 < "$archive")
fi
if [ "${actual%% *}" != "$checksum" ]; then
    printf 'Checksum mismatch for %s\n' "$asset.tar.gz" >&2
    exit 1
fi

tar -xzf "$archive" -C "$scratch" "$asset"
mkdir -p "$destination"
install -m 755 "$scratch/$asset" "$destination/codex-code-mode-host"
