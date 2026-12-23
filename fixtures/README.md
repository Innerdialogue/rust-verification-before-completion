# Fixtures

Minimal, zero-dependency Cargo crates illustrating common Rust **false-green** verification traps alongside their clean counterparts. Every crate has a distinct `[package] name`.

| Fixture | Trap Package | Clean Package | False-Green Trap Illustrated |
|---|---|---|---|
| `a-doctest-false-green` | `doctest_trap` | `doctest_clean` | `cargo check --all-targets` and `cargo test --lib` both pass (2 unit tests), but `cargo test --doc` (and full `cargo test`) **fails** on a stale doc example. |
| `b-feature-false-green` | `feature_trap` | `feature_clean` | Default `cargo test` passes (1 test), but `cargo test --features strict_slug` **fails** on a bug hidden behind an optional feature gate. |
| `c-rustdoc-false-green` | `rustdoc_trap` | `rustdoc_clean` | `cargo check --all-targets` and `cargo test` both pass with 0 compiler warnings, but `RUSTDOCFLAGS="-D warnings" cargo doc --no-deps` **fails** on a broken intra-doc link (`[`RetryPolicy`]`). |

## Verification

Run the portable verification script (POSIX `sh` + `cargo` only):

```sh
sh fixtures/verify.sh
```

`verify.sh`:
- Isolates `CARGO_TARGET_DIR` per crate inside a private `mktemp -d` directory cleaned up via `trap`.
- Records pre-existing `Cargo.lock` files before running Cargo and removes **only** newly generated `Cargo.lock` files on exit/interrupt/termination.
- Explicitly distinguishes **expected-fail trap checks** from **expected-pass clean checks** and unexpected failures.
- Runs `cargo clippy --all-targets -- -D warnings` on `clean/` crates (`SKIP` if `cargo clippy` is not installed).
- Runs `cargo fmt --check` on all crates (`SKIP` if `cargo fmt` is not installed).
