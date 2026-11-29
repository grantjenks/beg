# beg Tutorial

## Installation

### Cargo

Install `beg` with Rust 1.89 or newer.

```sh
cargo install beg
beg --version
```

The first run uses `curl` and `tar` to download and unpack the release
archive for your system. The launcher checks its SHA-256 digest and
caches `beg` and `codex-code-mode-host` together. Later runs use the
cached executables.

### GitHub Releases

Each archive has two executables, `beg` and `codex-code-mode-host`.
Install the two together in a directory on `PATH`. For example, on an
Apple Silicon Mac, download `beg-0.1.0-aarch64-apple-darwin.tar.gz` from
[GitHub Releases][releases] and run the following commands.

```sh
tar -xzf beg-0.1.0-aarch64-apple-darwin.tar.gz
cd beg-0.1.0-aarch64-apple-darwin
mkdir -p "$HOME/.local/bin"
install -m 755 beg codex-code-mode-host "$HOME/.local/bin/"
export PATH="$HOME/.local/bin:$PATH"
beg --version
```

On Linux, install Bubblewrap for sandboxed Codex commands. The Linux
release archives are built on Ubuntu 22.04.

### Get the Code

Clone the repository and build with Rust 1.99.1 or newer and a C/C++
toolchain. On Linux, install the `libcap` headers and `pkg-config`.

```sh
git clone https://github.com/grantjenks/beg.git
cd beg
cargo install --path . --locked --root "$HOME/.local"
./tools/install-code-mode-host.sh "$HOME/.local/bin"
export PATH="$HOME/.local/bin:$PATH"
beg --version
```

The helper install script checks the archive for the pinned Codex release
and installs the executable as `codex-code-mode-host`. Prepared filters
use this helper, as do models that require Codex Code Mode.
[Codex release assets][release-assets]

You can also run a build from the checkout.

```sh
cargo build --locked
./tools/install-code-mode-host.sh target/debug
export PATH="$PWD/target/debug:$PATH"
```

## Sign in

If you already use Codex, `beg` can use the same login and configuration.
To use a separate Codex home, create it and sign in there with a matching
version of the Codex CLI.

```sh
export BEG_CODEX_HOME="$HOME/.beg-codex"
mkdir -p "$BEG_CODEX_HOME"
CODEX_HOME="$BEG_CODEX_HOME" codex login
```

You can also supply a `CODEX_API_KEY` or `OPENAI_API_KEY` in the
environment. Sign in before running a script. `beg` runs Codex
noninteractively, so stdin is available for the script. The
[Command Line Reference][cli] lists the configuration variables.

## Use Claude Code

`beg` can also start an installed `claude` from `PATH`. Use Claude Code
2.1.259 or later for noninteractive permission handling. Claude handles
its own authentication. For API access, set `ANTHROPIC_API_KEY` before
running the script. [Claude Code authentication][claude-auth]

```sh
printf 'other\ntwo words here' | BEG_BACKEND=claude ./examples/findlines 'two words'
```

Automatic selection tries a compatible embedded program, a cached
program, and then Codex. If Codex needs a login or can't load its
configuration, `beg` tries Claude Code. Use `BEG_BACKEND=codex` or
`BEG_BACKEND=claude` to choose which backend handles uncached work.
[Command Line Reference][cli]

## Your first script

Save the following as `topwords`. The shebang tells the shell which
interpreter to use. After that, write the rules that determine the output.

```text
#!/usr/bin/env beg

Read text from stdin and print its most frequent words.

Accept zero or one argument. With no argument, print up to 10 words.
Otherwise, the argument must be a positive decimal integer giving the limit.
For any other arguments, write a short usage message to stderr and exit 2.

A word is a maximal run of ASCII letters A through Z or a through z.
Treat uppercase and lowercase as equivalent.
Count every occurrence exactly.

Print one line per word: the decimal count, a tab, and the lowercase word.
Sort by decreasing count, breaking ties alphabetically.
Print no heading, explanation, or other text.
Empty input produces no output.

Exit 0 after successful completion, or 1 if the input cannot be processed.
```

Make the file executable and pipe in some text.

```console
$ chmod +x topwords
$ printf 'Pear pear apple. APPLE pear!\n' | BEG_EXEC=inherit ./topwords 2
3	pear
2	apple
$ echo "$?"
0
```

Try a limit of `0` and check `$?` again. The script should print a usage
message on stderr and exit `2`.

`BEG_EXEC=inherit` lets a script connect a child directly to its streams.
Use it for scripts you trust. A child started this way has your filesystem
and network permissions. Native Codex commands use the configured Codex
sandbox. [Process Contract][process]

## Run it again

You can pass the script path to `beg` explicitly. The terminal controls
redirection the same way in either form.

```sh
BEG_EXEC=inherit beg --timeout 60s topwords 10 < book.txt > counts.tsv
```

On the first run, the backend can prepare a word counter. With a prepared program
available, subsequent runs can count new input locally. An identical run can
reuse the earlier output and exit status. Use a fresh trace to see which
path a run took. [Caching][caching] · [Tracing][tracing]

Try [Examples][examples] for scripts that work with files, a request
environment, and long-running commands.

[releases]: https://github.com/grantjenks/beg/releases
[release-assets]: https://github.com/openai/codex/releases/expanded_assets/rust-v0.171.0-alpha.13
[cli]: cli.md
[process]: process.md
[caching]: caching.md
[tracing]: tracing.md
[examples]: examples.md
[claude-auth]: https://code.claude.com/docs/en/authentication
