# Development and Support

## Reporting issues

Search the issue tracker for an existing report. If you open a new
issue, include the script, the command that ran it, the platform, and
the output of `beg --version`. Include the expected stdout, stderr,
and exit status where they matter. A small example that reproduces
the problem makes it easier to turn the report into a test.
[GitHub Issue Tracker][issues]

For a problem with a live run, include the model and the relevant
events from its trace. [Tracing][tracing]

## Get the code

```sh
git clone https://github.com/grantjenks/beg.git
cd beg
cargo build --locked
./tools/install-code-mode-host.sh target/debug
```

See the [Tutorial][installation] for build prerequisites and the
matching code-mode host.

## Testing

Run the default suite from the checkout.

```sh
cargo test --locked
```

The process tests use a controlled app server selected with the
`BEG_CODEX` executable override. The fixture runs on private protocol
pipes. The script's stdin, stdout, and stderr are real Unix descriptors.
These tests exercise binary data, short reads, argv, signals, child
cleanup, and deadlines without paid model calls.

With local Unix sockets available and `codex-code-mode-host` beside the
built `beg`, include the Claude Code protocol fixtures and the tests
that prepare and reuse a filter, replay a CGI response, and run an
embedded program from a read-only copy.

```sh
cargo test --locked --test process_contract -- --include-ignored
```

The embedded-runtime tests use localhost listeners and synthetic
API keys to exercise native commands and dynamic tools. The filter
test in this suite also uses the matching host.

```sh
cargo test --locked --test embedded -- --ignored
```

Use live runs to test what a model makes of the English scripts.
For `topwords`, compare stdout and the exit status to a deterministic
reference. Include empty input, tied counts, invalid limits, and
files larger than the model context. Measure latency, model calls,
token usage, and bytes sent to the model separately from correctness.
Repeat the runs with the model and settings recorded so the results
can be compared.

## GitHub Actions

GitHub Actions runs the fixture tests on Linux x86-64 and Apple
Silicon. It uses a development build and saves compiled Rust
dependencies between runs. The first build fills the cache.
[CI workflow][ci]

## Live Tests

There is also a test that pipes a line through each backend and checks
the bytes that come back. To run it, create a separate OpenAI API
project and Claude API workspace for CI.

For OpenAI, create a service account key in the project. Set the key
to Restricted and allow Responses writes and Models reads. In the
project's limits, allow `gpt-5.4-mini`, set low rate limits, and turn
on **Enforce a hard limit** for the monthly spend limit. Allow for a
small delay in enforcement. [OpenAI projects][openai-projects] ·
[OpenAI spend limits][openai-spend]

For Claude, create an API key in the workspace and set its monthly
spend and rate limits. The test uses `claude-haiku-5-5`.
[Claude API limits][claude-limits]

Add the keys as secrets in the GitHub environment named `live-ci`.
Set the environment's deployment branches to `main`. The GitHub CLI
prompts for each value.

```sh
gh secret set BEG_CI_OPENAI_API_KEY --env live-ci
gh secret set BEG_CI_ANTHROPIC_API_KEY --env live-ci
```

In GitHub Actions, open **CI**, choose **Run workflow** on `main`, and
select the live tests. Each step receives the key for its own backend.

## Building the documentation

From the repository root, run:

```sh
uv run --python 3.13 --with sphinx==8.2.3 --with myst-parser==4.0.1 \
  --with gjtheme==1.1.0 --exclude-newer-package gjtheme=2026-12-12T21:24:40Z \
  sphinx-build -W -b html docs docs/_build/html
```

Open `docs/_build/html/index.html` to preview the guide.

## Releasing

The Release workflow builds on Linux and macOS, on Arm and x86-64.
It tests each optimized build, extracts its archive and runs an
embedded script from the extracted copy.
[Release workflow][release-workflow]

To publish a beta, run **Release** from `main` in GitHub Actions and
enter the version tag in `beta_tag`. The workflow tags the tested
commit and publishes a GitHub prerelease. Leave `beta_tag` blank to
build the archives without publishing. Leave `crate_tag` blank for
either of these runs.

For a regular release, push a version tag that matches `Cargo.toml`.

```sh
git tag v0.1.1
git push origin v0.1.1
```

After the tests pass, GitHub Actions creates a release with the
archives and `SHA256SUMS`. The archives contain `beg`, the matching
`codex-code-mode-host`, the Apache-2.0 license, and the Codex notices.
[GitHub Releases][releases]

### Crates.io

After publishing the GitHub release, the same workflow stages the
crate with the tag's version and the release's `SHA256SUMS`. The
`crates-io` environment uses Trusted Publishing to get a short-lived
credential for the upload.

To retry crates.io after a GitHub release is available, run **Release**
on `main` with the existing version tag in `crate_tag`. This uses the
published archives. If that version is already on crates.io, the run
verifies the package and the publishing credential.

## Contributing

1. Search the issue tracker or open an issue to discuss the change.
2. Make your changes in a branch.
3. For a bug fix, include a test that reproduces the bug.
4. Open a pull request with the test results.

## Open questions

A Windows port would need to account for its process handles and
signal semantics.
Full terminal job control is an area for later work.

[issues]: https://github.com/grantjenks/beg/issues
[tracing]: tracing.md
[installation]: tutorial.md#installation
[ci]: https://github.com/grantjenks/beg/actions/workflows/ci.yml
[release-workflow]: https://github.com/grantjenks/beg/actions/workflows/release.yml
[releases]: https://github.com/grantjenks/beg/releases
[openai-projects]: https://help.openai.com/en/articles/9186755-managing-projects-in-the-api-platform
[openai-spend]: https://developers.openai.com/api/docs/guides/spend-limits
[claude-limits]: https://platform.claude.com/docs/en/api/rate-limits
