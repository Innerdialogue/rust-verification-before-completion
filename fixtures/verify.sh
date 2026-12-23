#!/bin/sh
# Verifies the rust-verification-before-completion fixtures. POSIX sh + cargo only.
# Exit 0 if every expected-pass and expected-fail check matches expectations, 1 otherwise.
# - Isolates CARGO_TARGET_DIR per crate inside a private mktemp -d root.
# - Records pre-existing Cargo.lock files and deletes ONLY newly generated
#   Cargo.lock files on exit/interrupt/termination.
set -u
cd "$(dirname "$0")" || exit 1
fails=0

CRATE_DIRS="
a-doctest-false-green/trap
a-doctest-false-green/clean
b-feature-false-green/trap
b-feature-false-green/clean
c-rustdoc-false-green/trap
c-rustdoc-false-green/clean
"

tmp_root=$(mktemp -d "${TMPDIR:-/tmp}/rvc-verify.XXXXXX") || exit 1
preexisting_locks="$tmp_root/preexisting_locks"
: > "$preexisting_locks"

for dir in $CRATE_DIRS; do
  if [ -f "$dir/Cargo.lock" ]; then
    printf '%s\n' "$dir/Cargo.lock" >> "$preexisting_locks"
  fi
done

cleanup() {
  for dir in $CRATE_DIRS; do
    lock="$dir/Cargo.lock"
    if [ -f "$lock" ] && ! grep -qxF "$lock" "$preexisting_locks" 2>/dev/null; then
      rm -f "$lock"
    fi
  done
  rm -rf "$tmp_root"
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

has_clippy=0
if cargo clippy --version >/dev/null 2>&1; then
  has_clippy=1
fi

has_fmt=0
if cargo fmt --version >/dev/null 2>&1; then
  has_fmt=1
fi

target_for() {
  printf '%s/%s' "$tmp_root" "$(printf '%s' "$1" | tr '/: ' '___')"
}

check_cmd() { # dir expected_exit expected_text disallow_warnings label cmd...
  dir=$1
  expected_exit=$2
  expected_text=$3
  disallow_warnings=$4
  label=$5
  shift 5
  crate_target=$(target_for "$dir")
  out=$(cd "$dir" && CARGO_TARGET_DIR="$crate_target" "$@" 2>&1)
  code=$?
  matched=0
  if [ "$code" -eq "$expected_exit" ]; then
    if [ -z "$expected_text" ] || printf '%s' "$out" | grep -qF "$expected_text"; then
      matched=1
    fi
  fi
  if [ "$matched" -eq 1 ]; then
    if [ "$expected_exit" -eq 0 ]; then
      echo "OK    $label (expected pass, exit $code)"
    else
      echo "OK    $label (expected fail, exit $code)"
    fi
  else
    echo "BAD   $label (unexpected exit $code, expected $expected_exit)"
    printf '%s\n' "$out" | sed 's/^/      /'
    fails=$((fails + 1))
  fi
  if [ "$disallow_warnings" -eq 1 ] && printf '%s' "$out" | grep -q '^warning'; then
    echo "WARN  $label produced compiler warnings"
    fails=$((fails + 1))
  fi
}

check_doc_strict() { # dir expected_exit expected_text label
  dir=$1
  expected_exit=$2
  expected_text=$3
  label=$4
  crate_target=$(target_for "$dir")
  out=$(cd "$dir" && CARGO_TARGET_DIR="$crate_target" RUSTDOCFLAGS="-D warnings" cargo doc --no-deps 2>&1)
  code=$?
  matched=0
  if [ "$code" -eq "$expected_exit" ]; then
    if [ -z "$expected_text" ] || printf '%s' "$out" | grep -qF "$expected_text"; then
      matched=1
    fi
  fi
  if [ "$matched" -eq 1 ]; then
    if [ "$expected_exit" -eq 0 ]; then
      echo "OK    $label (expected pass, exit $code)"
    else
      echo "OK    $label (expected fail, exit $code)"
    fi
  else
    echo "BAD   $label (unexpected exit $code, expected $expected_exit)"
    printf '%s\n' "$out" | sed 's/^/      /'
    fails=$((fails + 1))
  fi
}

check_clippy() { # dir label
  dir=$1
  label=$2
  if [ "$has_clippy" -eq 0 ]; then
    echo "SKIP  $label clippy (cargo clippy not installed)"
    return 0
  fi
  crate_target=$(target_for "$dir")
  out=$(cd "$dir" && CARGO_TARGET_DIR="$crate_target" cargo clippy --all-targets -- -D warnings 2>&1)
  code=$?
  if [ "$code" -eq 0 ]; then
    echo "OK    $label clippy (expected pass, exit 0)"
  else
    echo "BAD   $label clippy (unexpected exit $code)"
    printf '%s\n' "$out" | sed 's/^/      /'
    fails=$((fails + 1))
  fi
}

check_fmt() { # dir label
  dir=$1
  label=$2
  if [ "$has_fmt" -eq 0 ]; then
    echo "SKIP  $label fmt (cargo fmt not installed)"
    return 0
  fi
  out=$(cd "$dir" && cargo fmt --check 2>&1)
  code=$?
  if [ "$code" -eq 0 ]; then
    echo "OK    $label fmt (expected pass, exit 0)"
  else
    echo "BAD   $label fmt (unexpected exit $code)"
    printf '%s\n' "$out" | sed 's/^/      /'
    fails=$((fails + 1))
  fi
}

# Fixture A: doctest false-green trap vs clean
check_cmd a-doctest-false-green/trap  0   ""         1 "A trap check --all-targets" cargo check --all-targets
check_cmd a-doctest-false-green/trap  0   "2 passed" 1 "A trap test --lib (false green)" cargo test --lib
check_cmd a-doctest-false-green/trap  101 "1 failed" 0 "A trap test --doc (catches stale doctest)" cargo test --doc
check_cmd a-doctest-false-green/clean 0   ""         1 "A clean check --all-targets" cargo check --all-targets
check_cmd a-doctest-false-green/clean 0   "2 passed" 1 "A clean test --lib" cargo test --lib
check_cmd a-doctest-false-green/clean 0   "1 passed" 1 "A clean test --doc" cargo test --doc

# Fixture B: optional feature false-green trap vs clean
check_cmd b-feature-false-green/trap  0   "1 passed" 1 "B trap default test (false green)" cargo test
check_cmd b-feature-false-green/trap  101 "rejects_empty_strict_slug" 0 "B trap test --features strict_slug (catches feature bug)" cargo test --features strict_slug
check_cmd b-feature-false-green/clean 0   "1 passed" 1 "B clean test --no-default-features" cargo test --no-default-features
check_cmd b-feature-false-green/clean 0   "2 passed" 1 "B clean test --features strict_slug" cargo test --features strict_slug

# Fixture C: rustdoc broken intra-doc link trap vs clean
check_cmd        c-rustdoc-false-green/trap  0   "1 passed" 1 "C trap test (false green)" cargo test
check_doc_strict c-rustdoc-false-green/trap  101 "broken_intra_doc_links" "C trap doc -D warnings (catches broken link)"
check_cmd        c-rustdoc-false-green/clean 0   "1 passed" 1 "C clean test" cargo test
check_doc_strict c-rustdoc-false-green/clean 0   ""         "C clean doc -D warnings"

# Optional Clippy (on clean crates) & rustfmt (on all crates)
check_clippy a-doctest-false-green/clean "A clean"
check_clippy b-feature-false-green/clean "B clean"
check_clippy c-rustdoc-false-green/clean "C clean"

check_fmt a-doctest-false-green/trap  "A trap"
check_fmt a-doctest-false-green/clean "A clean"
check_fmt b-feature-false-green/trap  "B trap"
check_fmt b-feature-false-green/clean "B clean"
check_fmt c-rustdoc-false-green/trap  "C trap"
check_fmt c-rustdoc-false-green/clean "C clean"

if find . -type d -name target | grep -q .; then
  echo "BAD   found leftover target/ directory under fixtures/"
  fails=$((fails + 1))
fi

if [ "$fails" -eq 0 ]; then
  echo "All fixture checks matched expectations."
  exit 0
fi
echo "$fails fixture check(s) did not match expectations."
exit 1
