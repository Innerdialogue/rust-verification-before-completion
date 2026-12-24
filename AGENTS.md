# rust-verification-before-completion: agent instructions

## Purpose

This repository packages the `rust-verification-before-completion` agent skill: it refuses to call Rust work fixed, passing, or done without fresh verification evidence, maps every completion claim to the exact Cargo command that proves it, and reports each gate as Passed, Failed, or Not run.

## Repository layout

```
rust-verification-before-completion/
├── SKILL.md                  # the skill instructions (YAML frontmatter + workflow)
├── README.md                 # usage, install, prerequisites, fixture commands, attribution
├── AGENTS.md                 # this file
├── llms.txt                  # machine-readable index of the skill and reference files
├── references/               # supporting guides loaded by SKILL.md
│   ├── cargo-gate-matrix.md
│   ├── rust-false-green-traps.md
│   └── red-green-checklist.md
├── fixtures/                 # trap/clean Cargo crates
│   ├── README.md             # what each fixture models
│   ├── verify.sh             # verification runner
│   ├── a-doctest-false-green/      # trap/ and clean/
│   ├── b-feature-false-green/      # trap/ and clean/
│   └── c-rustdoc-false-green/      # trap/ and clean/
├── .github/workflows/ci.yml  # read-only CI: SKILL.md frontmatter check + fixtures/verify.sh
├── LICENSE                   # MIT licence
└── .gitignore
```

## Verifying changes

```sh
sh fixtures/verify.sh
```

The script gives every Cargo invocation its own isolated temporary `CARGO_TARGET_DIR` inside a private `mktemp -d` root, so an inherited or shared `CARGO_TARGET_DIR` is never used, and removes that temporary directory afterwards. Cargo may generate `Cargo.lock` files; the script removes only the lockfiles newly created by the run and leaves pre-existing ones alone. Do not commit `target/` or `Cargo.lock`. Some fixtures are designed to fail, and the script passes only when those expected failures happen exactly as designed (see [`fixtures/README.md`](fixtures/README.md)).

## Rules for agents editing this repository

- Keep the `SKILL.md` YAML frontmatter valid: `name` must stay `rust-verification-before-completion` (matching the folder and repository), and `description` must stay non-empty and trigger-focused (when an agent should use the skill).
- Preserve expected-fail versus expected-pass fixture semantics:
  - Each `clean/` crate must pass all of its gates; each `trap/` crate passes the shallow command but must fail the gate that exposes the false green (doctests, a non-default feature, or rustdoc `-D warnings`).
  - Trap failures are expected fails: the script passes only when the exit code and expected output both match, so do not "fix" a trap crate.
- Do not weaken `fixtures/verify.sh` checks to make a run pass; fix the cause instead.
- Keep CI read-only: [`.github/workflows/ci.yml`](.github/workflows/ci.yml) must keep `permissions: contents: read`, with no deploy steps or secrets.
- Preserve the licence and attribution notices in `LICENSE` and the README Attribution section.
- Use `Innerdialogue` / `innerdialogue` only for the owner or author; never add personal names, emails, or private URLs.
