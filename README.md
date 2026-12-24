# rust-verification-before-completion

[![CI](https://github.com/Innerdialogue/rust-verification-before-completion/actions/workflows/ci.yml/badge.svg)](https://github.com/Innerdialogue/rust-verification-before-completion/actions/workflows/ci.yml)

A portable AI agent skill (`SKILL.md`) for refusing to call Rust work "fixed", "passing", "done", or "ready to merge" without **fresh verification evidence**. It matches every completion claim to the exact Cargo command that proves it, runs those gates after the final edit, checks common Rust false-green traps (skipped doctests, unchecked targets, untested feature flags, rustdoc warnings), asks for red-green proof when a bug fix is claimed to have a regression test, and reports every applicable gate as `Passed`, `Failed`, or `Not run`.

## When to use this skill

Use this skill right before wrapping up any Rust implementation, fix, refactor, simplification, or release preparation, whenever work is about to be claimed successful, passed back, committed, or opened as a PR. It catches cases such as:

- **Stale or partial evidence:** citing test output from before the last edit, or reporting a filtered test run as "all tests pass".
- **Skipped doctests:** `cargo test --lib` and `cargo check` pass, but `cargo test --doc` (or full `cargo test`) fails.
- **Untested feature flags:** default `cargo test` passes, but a bug sits behind an optional feature that only `--features` or `--all-features` builds.
- **Hidden rustdoc problems:** `cargo test` passes, but `RUSTDOCFLAGS="-D warnings" cargo doc --no-deps` fails on a broken intra-doc link.
- **Unverified regression tests:** a bug fix is claimed to be covered by a test that was never shown to fail without the fix.

It is not a substitute for finding and fixing the root cause of a failure (use `rust-systematic-debugging`), auditing or redesigning module or crate seams (use `rust-codebase-architecture`), simplifying working Rust code (use `rust-code-simplification`), or static read-only diff review where execution is not requested (mark Cargo gates `Not run` there).

## What's inside

| Path | Purpose |
| --- | --- |
| [`SKILL.md`](SKILL.md) | Core agent workflow: match claims to Cargo gates, run gates fresh after the last edit, check false-green traps and red-green proof, and deliver an honest evidence report |
| [`references/cargo-gate-matrix.md`](references/cargo-gate-matrix.md) | Core, feature/workspace, and optional release Cargo gates with claim-to-command mapping |
| [`references/rust-false-green-traps.md`](references/rust-false-green-traps.md) | Common Rust false-green failure modes and the exact commands that expose them |
| [`references/red-green-checklist.md`](references/red-green-checklist.md) | Red-green verification procedure for bug-fix regression tests |
| [`fixtures/verify.sh`](fixtures/verify.sh) | Verification runner for the trap/clean fixture crates, including expected-fail checks, Clippy, and rustfmt checks |
| [`fixtures/README.md`](fixtures/README.md) | Individual fixture crates and the false-green trap each trap/clean pair illustrates |
| [`.github/workflows/ci.yml`](.github/workflows/ci.yml) | Read-only CI (`contents: read`) validating `SKILL.md` frontmatter and running `fixtures/verify.sh` |

## Quick install

Clone or copy this repository as `rust-verification-before-completion` into your coding agent's skills directory (keeping `SKILL.md`, `references/`, and `fixtures/` together):

```sh
# Generic / shared agents directory
git clone https://github.com/Innerdialogue/rust-verification-before-completion.git .agents/skills/rust-verification-before-completion

# Claude Code
git clone https://github.com/Innerdialogue/rust-verification-before-completion.git .claude/skills/rust-verification-before-completion

# Cursor
git clone https://github.com/Innerdialogue/rust-verification-before-completion.git .cursor/skills/rust-verification-before-completion
```

Or point your agent directly at [`SKILL.md`](SKILL.md) before it reports that Rust work is complete.

## Repository layout

```
rust-verification-before-completion/
├── SKILL.md                                # the skill instructions
├── references/
│   ├── cargo-gate-matrix.md
│   ├── rust-false-green-traps.md
│   └── red-green-checklist.md
├── fixtures/                               # trap/clean Cargo crates
│   ├── README.md
│   ├── verify.sh
│   ├── a-doctest-false-green/              # trap/ and clean/
│   ├── b-feature-false-green/              # trap/ and clean/
│   └── c-rustdoc-false-green/              # trap/ and clean/
├── .github/
│   └── workflows/
│       └── ci.yml                          # read-only CI: metadata check + fixtures/verify.sh
├── README.md
├── LICENSE
└── .gitignore
```

## Prerequisites

- `cargo` and `rustdoc` (both ship with a standard Rust toolchain), needed to run the verification gates and the fixture crates.
- A POSIX shell (`sh`) to run the fixture verification script.
- Code that the user has authorised the agent to execute. When execution is not authorised, the skill reports the relevant commands as `Not run`.

Optional tools:

- `cargo-clippy` (`clippy`), for lint checks (`cargo clippy --all-targets -- -D warnings`).
- `rustfmt` (`cargo fmt`), for formatting checks (`cargo fmt --check`).
- `cargo-semver-checks`, for optional library API compatibility checks before a release.
- An installed MSRV toolchain, for optional `rust-version` checks.

The fixtures were tested with `rustc 1.85.1` / `cargo 1.85.1` / `rustdoc 1.85.1`.

## Running the fixture tests

From the repository root:

```sh
sh fixtures/verify.sh
```

The script gives each crate its own target directory inside a private `mktemp -d` root, so an inherited or shared `CARGO_TARGET_DIR` is never used, modified, or cleaned, and it removes that temporary root afterwards. It allows zero compiler warnings on the checks that are expected to pass.

Each fixture is a trap/clean pair with distinct package names:

- **A, `a-doctest-false-green`:** `doctest_trap` passes `cargo check --all-targets` and `cargo test --lib` (2 passed) but must fail `cargo test --doc` (exit 101, `1 failed`). `doctest_clean` must pass all three.
- **B, `b-feature-false-green`:** `feature_trap` passes default `cargo test` (1 passed) but must fail `cargo test --features strict_slug` (exit 101). `feature_clean` must pass `cargo test --no-default-features` (1 passed) and `cargo test --features strict_slug` (2 passed).
- **C, `c-rustdoc-false-green`:** `rustdoc_trap` passes `cargo test` (1 passed) but must fail `RUSTDOCFLAGS="-D warnings" cargo doc --no-deps` (exit 101, `broken_intra_doc_links`). `rustdoc_clean` must pass both.

The script treats each trap's failure as an **expected fail** and only succeeds when the exit code and the expected output both match, so an unexpected failure is still reported as a problem.

When `cargo clippy` is installed, the script runs `cargo clippy --all-targets -- -D warnings` on the three `clean/` crates only. The `trap/` crates are deliberately flawed examples of false greens; the `clean/` crates show the corrected state that a completion claim relies on, so they are the ones held to the lint gate. When `cargo fmt` is installed, it runs `cargo fmt --check` on all six crates. If either tool is missing, the script prints `SKIP` for those checks.

Running `cargo` in the fixtures generates `Cargo.lock` files. `verify.sh` records any lockfiles that already existed and removes only newly created ones when it exits or is interrupted. `**/Cargo.lock` is also listed in `.gitignore`.

Individual fixtures are described in [`fixtures/README.md`](fixtures/README.md).

## Continuous integration

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs on pushes and pull requests to `main` with read-only repository permissions (`contents: read`). It checks that `SKILL.md` has valid frontmatter with non-empty `name` and `description` fields, prints the Rust toolchain, rustdoc, Clippy, and rustfmt versions, runs `sh fixtures/verify.sh`, and confirms that no `Cargo.lock` or `target/` directory is left behind. Because `verify.sh` runs the Clippy and `cargo fmt --check` checks itself whenever those tools are installed, they are covered by that same run on runners that have Clippy and rustfmt.

## Tested Hosts

Cross-host assistant testing: **Not yet tested**.

The fixtures were verified locally with `rustc 1.85.1` / `cargo 1.85.1` / `rustdoc 1.85.1`. `cargo clippy` and `cargo fmt` were not installed locally, so the Clippy and rustfmt checks in `verify.sh` were skipped there. No assistant-level evaluation or A/B benchmark of the skill has been run.

## Attribution

Adapted for Rust and Cargo from [`skills/verification-before-completion/SKILL.md`](https://github.com/obra/superpowers/blob/main/skills/verification-before-completion/SKILL.md) in [obra/superpowers](https://github.com/obra/superpowers) (MIT licence). The iron-rule framing ("no completion claims without fresh verification evidence"), the claim-to-command gate flow, the red-green regression proof check, and the anti-rationalisation framing come from that skill. All Rust gate matrices, false-green guidance, checklists, and Cargo fixtures were written for this repository.

## Licence

[MIT](LICENSE)
