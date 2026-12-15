#!/usr/bin/env bash
# Validates release version metadata (pubspec version, changelog entry, tag).
# Dependency-free; used by CI and the release workflow.
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
usage:
  tool/check-release-version.sh version
  tool/check-release-version.sh tag <vX.Y.Z>
EOF
  exit 64
}

fail() {
  printf 'check-release-version: %s\n' "$1" >&2
  exit 1
}

repo_root() {
  local root
  if ! root="$(git rev-parse --show-toplevel 2>/dev/null)"; then
    fail "not inside a git repository; run from the WorkTrack checkout."
  fi
  printf '%s\n' "$root"
}

read_pubspec_version() {
  local version
  version="$(sed -n 's/^version:[[:space:]]*\([0-9][^+[:space:]]*\).*/\1/p' pubspec.yaml | head -n 1)"
  if [ -z "$version" ]; then
    fail "could not read the version from pubspec.yaml."
  fi
  printf '%s\n' "$version"
}

read_pubspec_version_at_ref() {
  local ref="$1"
  local version
  if ! version="$(git show "${ref}:pubspec.yaml" 2>/dev/null | sed -n 's/^version:[[:space:]]*\([0-9][^+[:space:]]*\).*/\1/p' | head -n 1)"; then
    fail "could not read the version from ${ref}:pubspec.yaml."
  fi
  if [ -z "$version" ]; then
    fail "could not read the version from ${ref}:pubspec.yaml."
  fi
  printf '%s\n' "$version"
}

normalize_numeric_component() {
  local value="$1"
  while [ "${#value}" -gt 1 ] && [ "${value#0}" != "$value" ]; do
    value="${value#0}"
  done
  printf '%s\n' "$value"
}

compare_numeric_components() {
  local left right
  left="$(normalize_numeric_component "$1")"
  right="$(normalize_numeric_component "$2")"

  if [ "${#left}" -lt "${#right}" ]; then
    printf '%s\n' -1
  elif [ "${#left}" -gt "${#right}" ]; then
    printf '%s\n' 1
  elif [ "$left" = "$right" ]; then
    printf '%s\n' 0
  elif [[ "$left" < "$right" ]]; then
    printf '%s\n' -1
  else
    printf '%s\n' 1
  fi
}

compare_semver() {
  local left="$1"
  local right="$2"
  local left_major="${left%%.*}"
  local left_remainder="${left#*.}"
  local left_minor="${left_remainder%%.*}"
  local left_patch="${left_remainder#*.}"
  local right_major="${right%%.*}"
  local right_remainder="${right#*.}"
  local right_minor="${right_remainder%%.*}"
  local right_patch="${right_remainder#*.}"
  local comparison
  local LC_ALL=C

  comparison="$(compare_numeric_components "$left_major" "$right_major")"
  if [ "$comparison" != 0 ]; then
    printf '%s\n' "$comparison"
    return
  fi

  comparison="$(compare_numeric_components "$left_minor" "$right_minor")"
  if [ "$comparison" != 0 ]; then
    printf '%s\n' "$comparison"
    return
  fi

  compare_numeric_components "$left_patch" "$right_patch"
}

assert_changelog_contains() {
  local version="$1"
  if [ ! -f lib/core/changelog/changelog.dart ]; then
    fail "lib/core/changelog/changelog.dart not found."
  fi
  # The changelog uses single-quoted version keys like: '1.1.0': {
  if ! grep -Fq "'${version}':" lib/core/changelog/changelog.dart; then
    fail "changelog is missing an entry for version '${version}' (expected a '${version}': key in lib/core/changelog/changelog.dart)."
  fi
}

cmd_version() {
  local root version
  root="$(repo_root)"
  cd "$root"

  version="$(read_pubspec_version)"
  assert_changelog_contains "$version"

  printf 'check-release-version: ok (pubspec %s, changelog entry present)\n' "$version"
}

cmd_tag() {
  local tag="${1:-}"
  if [ -z "$tag" ]; then
    fail "missing tag argument (expected vX.Y.Z)."
  fi

  case "$tag" in
    v[0-9]*.[0-9]*.[0-9]*) ;;
    *)
      fail "invalid tag '${tag}': expected format vX.Y.Z (digits and dots, leading 'v')."
      ;;
  esac
  # Strict format check: v<digits>.<digits>.<digits> only.
  if ! printf '%s\n' "$tag" | grep -Eq '^v[0-9]+\.[0-9]+\.[0-9]+$'; then
    fail "invalid tag '${tag}': expected format vX.Y.Z (digits and dots, leading 'v')."
  fi

  local root tag_version
  root="$(repo_root)"
  cd "$root"

  tag_version="${tag#v}"

  # Resolve the tag commit. The tag must exist (release builds run on tag refs).
  local tag_commit
  if ! tag_commit="$(git rev-parse --verify --quiet "${tag}^{commit}")"; then
    fail "tag '${tag}' was not found locally. Fetch tags before running the tag check."
  fi

  # Ensure we have an origin/main ref to compare against.
  if ! git rev-parse --verify --quiet "origin/main^{commit}" >/dev/null; then
    fail "origin/main is not available locally. Fetch origin/main before running the tag check."
  fi

  local main_version comparison
  main_version="$(read_pubspec_version_at_ref origin/main)"
  if ! printf '%s\n' "$main_version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then
    fail "origin/main pubspec version '${main_version}' is not a valid X.Y.Z version."
  fi

  if ! git merge-base --is-ancestor "$tag_commit" origin/main; then
    fail "tag ${tag} (${tag_commit}) does not point to a commit on origin/main."
  fi

  comparison="$(compare_semver "$tag_version" "$main_version")"
  if [ "$comparison" = -1 ]; then
    fail "tag ${tag} is older than origin/main version ${main_version}; refusing to publish a historical release."
  fi

  local version
  version="$(read_pubspec_version)"
  if [ "$tag_version" != "$version" ]; then
    fail "tag ${tag} does not match pubspec version ${version}."
  fi

  assert_changelog_contains "$version"

  printf 'check-release-version: ok (tag %s matches pubspec %s, changelog entry present, tag commit is on origin/main)\n' "$tag" "$version"
}

main() {
  if [ "$#" -lt 1 ]; then
    usage
  fi

  local command="$1"
  shift

  case "$command" in
    version)
      if [ "$#" -ne 0 ]; then
        usage
      fi
      cmd_version
      ;;
    tag)
      if [ "$#" -ne 1 ]; then
        usage
      fi
      cmd_tag "$1"
      ;;
    -h|--help|help)
      usage
      ;;
    *)
      fail "unknown command '${command}'."
      ;;
  esac
}

main "$@"
