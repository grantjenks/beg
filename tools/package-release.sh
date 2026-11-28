#!/bin/sh
set -eu

if [ "$#" -ne 3 ]; then
    printf 'Usage: %s BUILD_DIRECTORY TARGET OUTPUT_DIRECTORY\n' "$0" >&2
    exit 2
fi

build=$1
target=$2
output=$3
project=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
version=$("$build/beg" --version)
bundle=beg-${version#beg }-$target

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' 0
trap 'exit 1' HUP INT TERM
stage=$scratch/$bundle
mkdir -p "$stage" "$scratch/install"
install -m 755 "$build/beg" "$build/codex-code-mode-host" "$stage/"
install -m 644 "$project/LICENSE" "$project/NOTICE" "$stage/"
tar -czf "$scratch/$bundle.tar.gz" -C "$scratch" "$bundle"

tar -xzf "$scratch/$bundle.tar.gz" -C "$scratch/install"
installed=$scratch/install/$bundle
"$installed/beg" --version
cat > "$scratch/smoke" <<'EOF'
#!/usr/bin/env beg

Write hello from beg to stdout with a newline and exit 0.

---
format_version: 1
source:
  sha256: ebc84242ded58fd97b5ca8250658db91fdb1b220ac1e5f583cdb84119eb186a7
program:
  runner: javascript-v1
  preparation_version: 2
  stdin: unused
  code: |
    function checkArgs() { return null; }
    async function run(argv, io) {
      await io.write("stdout", "hello from beg\n");
      return 0;
    }
EOF
chmod +x "$scratch/smoke"
PATH="$installed:$PATH" BEG_BACKEND=codex BEG_CODEX_HOME="$scratch/unconfigured" \
    BEG_DEBUG=0 BEG_TRACE= BEG_OPEN_TRACE=0 BEG_EXEC=deny BEG_ENV= \
    XDG_CACHE_HOME="$scratch/cache" "$scratch/smoke" > "$scratch/actual"
printf 'hello from beg\n' > "$scratch/expected"
cmp "$scratch/expected" "$scratch/actual"

mkdir -p "$output"
mv "$scratch/$bundle.tar.gz" "$output/"
printf '%s\n' "$output/$bundle.tar.gz"
