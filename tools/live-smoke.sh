#!/bin/sh
set -eu

if [ "$#" -ne 3 ]; then
    printf 'Usage: %s BEG_EXECUTABLE BACKEND MODEL\n' "$0" >&2
    exit 2
fi

case "$1" in
    /*) beg=$1 ;;
    *) beg=$PWD/$1 ;;
esac
backend=$2
model=$3

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' 0
trap 'exit 1' HUP INT TERM
cd "$scratch"
mkdir codex
printf "cli_auth_credentials_store = 'file'\n" > codex/config.toml
printf 'Copy stdin to stdout byte for byte. Exit 0 after reaching EOF.\n' > script
printf 'hello from beg\n' > input
touch cache-disabled

# A cache path that is a file skips preparation and exercises the live tools.
BEG_BACKEND="$backend" BEG_CODEX_HOME="$scratch/codex" CLAUDE_CONFIG_DIR="$scratch/claude" \
    XDG_CACHE_HOME="$scratch/cache-disabled" BEG_EXEC=deny BEG_DEBUG=0 BEG_TRACE= BEG_OPEN_TRACE=0 \
    "$beg" --model "$model" --timeout 60s script < input > output
cmp input output
