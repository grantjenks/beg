# beg

Run English scripts as Unix processes.

```sh
cargo install beg
beg --version
```

The first run uses `curl` and `tar` to fetch and unpack the matching
[GitHub release][releases]. It checks the archive's SHA-256 digest and
caches `beg` and `codex-code-mode-host` together. Later runs use the
cached executables. Install a release archive directly to set up
`beg` on a machine without network access.

Release archives are available on macOS and glibc-based Linux, on
Arm64 and x86-64.

See the [Tutorial] for installation, sign-in, and your first script.

[releases]: https://github.com/grantjenks/beg/releases
[Tutorial]: https://github.com/grantjenks/beg/blob/main/docs/tutorial.md
