#!/usr/bin/env bash
# Single verification gate for WorkTrack: must exit 0 before any PR.
set -euo pipefail

if ! root=$(git rev-parse --show-toplevel 2>/dev/null); then
  echo "verify: not inside a git repository; run from the WorkTrack checkout." >&2
  exit 1
fi
cd "$root" || {
  echo "verify: cannot cd to repository root: $root" >&2
  exit 1
}

banner() {
  printf '==> [%s/4] %s\n' "$1" "$2"
}

fail() {
  printf 'verify: FAILED at %s\n' "$1" >&2
  printf 'verify: failing command: %s\n' "$2" >&2
  exit 1
}

# Snapshot l10n state before anything regenerates it: `flutter pub get` also
# runs gen-l10n, so a snapshot inside step 2 would already be normalized.
# Note: drift detection compares snapshots, so it is only meaningful when
# lib/l10n is clean at the start (the skill's Phase 0 enforces this). A dirty
# tree at entry degrades the check to a warning rather than a failure.
if [ -n "$(git status --porcelain -- lib/l10n 2>/dev/null)" ]; then
  printf 'verify: warning: lib/l10n is already dirty; drift detection is degraded. Commit or revert first for a reliable check.\n' >&2
fi
l10n_before=$(git status --porcelain -- lib/l10n) ||
  fail "l10n snapshot (before pub get)" "git status --porcelain -- lib/l10n"

banner 1 "flutter pub get"
flutter pub get || fail "flutter pub get" "flutter pub get"

banner 2 "flutter gen-l10n (and l10n drift check)"
flutter gen-l10n || fail "flutter gen-l10n" "flutter gen-l10n"
l10n_after=$(git status --porcelain -- lib/l10n) ||
  fail "l10n snapshot (after gen-l10n)" "git status --porcelain -- lib/l10n"
if [ "$l10n_before" != "$l10n_after" ]; then
  printf '%s\n' 'l10n drift: flutter gen-l10n changed lib/l10n. Run flutter gen-l10n and include the generated files in the commit.' >&2
  printf 'before gen-l10n:\n%s\n' "$l10n_before" >&2
  printf 'after gen-l10n:\n%s\n' "$l10n_after" >&2
  fail "l10n drift check" "flutter gen-l10n"
fi

banner 3 "flutter analyze"
flutter analyze || fail "flutter analyze" "flutter analyze"

banner 4 "flutter test"
flutter test || fail "flutter test" "flutter test"

printf 'verify: OK\n'
