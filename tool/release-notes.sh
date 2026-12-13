#!/usr/bin/env bash
# Generates the GitHub release body for a tag from the commits since the previous
# tag, grouped by conventional-commit type. Only git and coreutils are required.
#
# Usage: tool/release-notes.sh <tag> [previous-tag]
#
# The tag does not have to exist yet: when it is missing the script reads HEAD so
# notes can be previewed before tagging. If docs/release-notes/<tag>.md exists it
# is placed first under "Upgrade notes" (changes the user must read before
# updating). Build-only groups (Internals/Other) are collapsed so the body stays
# readable.
set -euo pipefail

repo_url="${RELEASE_NOTES_REPO_URL:-https://github.com/lexusletz/WorkTrack}"
groups="Features Fixes Performance Internals Other"
visible_groups="Features Fixes Performance"

usage() {
  printf 'usage: %s <tag> [previous-tag]\n' "$0" >&2
}

if [ "$#" -lt 1 ] || [ -z "${1:-}" ]; then
  usage
  exit 64
fi

tag="$1"
prev="${2:-}"

if ! root="$(git rev-parse --show-toplevel 2>/dev/null)"; then
  printf 'release-notes: not inside a git repository.\n' >&2
  exit 1
fi
cd "$root"

end="$tag"
if ! git rev-parse --verify --quiet "${tag}^{commit}" >/dev/null; then
  printf 'release-notes: tag %s not found; using HEAD so notes can be previewed.\n' "$tag" >&2
  end="HEAD"
fi

if [ -z "$prev" ]; then
  prev="$(git describe --tags --abbrev=0 --match 'v*' "${tag}^" 2>/dev/null || true)"
fi
if [ -z "$prev" ]; then
  prev="$(git describe --tags --abbrev=0 --match 'v*' "$end" 2>/dev/null || true)"
fi
if [ -z "$prev" ]; then
  printf 'release-notes: cannot infer the previous tag; pass it as the second argument.\n' >&2
  exit 1
fi
if [ "$prev" = "$end" ] || [ "$prev" = "$tag" ]; then
  printf 'release-notes: no commits between %s and %s.\n' "$prev" "$tag" >&2
  exit 1
fi

tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/worktrack-release-notes.XXXXXX")"
trap 'rm -rf "$tmpdir"' EXIT
for group in $groups; do
  : > "$tmpdir/$group"
done

# Kept in a variable: bash 3.2 (macOS /bin/bash) cannot parse this pattern inline.
conventional_regex='^([A-Za-z]+)(\(([^)]*)\))?!?:[[:space:]]*(.+)$'

# Capture the log into a variable instead of using process substitution: this
# propagates a git failure through set -e instead of silently producing an empty
# body.
if ! commits="$(git log --no-merges --format='%s' "$prev..$end")"; then
  printf 'release-notes: git log failed for %s..%s.\n' "$prev" "$end" >&2
  exit 1
fi

while IFS= read -r subject; do
  [ -n "$subject" ] || continue
  type=""
  scope=""
  description="$subject"
  if [[ "$subject" =~ $conventional_regex ]]; then
    type="$(printf '%s' "${BASH_REMATCH[1]}" | tr '[:upper:]' '[:lower:]')"
    scope="${BASH_REMATCH[3]}"
    description="${BASH_REMATCH[4]}"
  fi
  case "$type" in
    feat) group="Features" ;;
    fix) group="Fixes" ;;
    perf) group="Performance" ;;
    refactor|build|ci|chore|docs|test|style) group="Internals" ;;
    *) group="Other" ;;
  esac
  if [ -n "$scope" ]; then
    printf '%s\n' "- **$scope:** $description" >> "$tmpdir/$group"
  else
    printf '%s\n' "- $description" >> "$tmpdir/$group"
  fi
done <<< "$commits"

# Upgrade notes go first: users must see the reinstall/signing warning before
# the list of changes.
upgrade_notes="docs/release-notes/${tag}.md"
if [ -f "$upgrade_notes" ]; then
  printf '### Upgrade notes\n\n'
  cat "$upgrade_notes"
  printf '\n'
fi

printf 'Changes since `%s`.\n' "$prev"
for group in $visible_groups; do
  if [ -s "$tmpdir/$group" ]; then
    printf '\n### %s\n\n' "$group"
    cat "$tmpdir/$group"
  fi
done

if [ -s "$tmpdir/Internals" ] || [ -s "$tmpdir/Other" ]; then
  printf '\n<details>\n<summary>Internals</summary>\n'
  if [ -s "$tmpdir/Internals" ]; then
    printf '\n#### Internals\n\n'
    cat "$tmpdir/Internals"
  fi
  if [ -s "$tmpdir/Other" ]; then
    printf '\n#### Other\n\n'
    cat "$tmpdir/Other"
  fi
  printf '\n</details>\n'
fi

printf '\n**Full changelog:** [`%s...%s`](%s/compare/%s...%s)\n' \
  "$prev" "$tag" "$repo_url" "$prev" "$tag"
