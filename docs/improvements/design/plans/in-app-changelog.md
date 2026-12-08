# Fix: Users don't see what's new after an update

> Follow the steps in order. Run every check. If anything in "STOP if" happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/in-app-changelog
- **Needs new dependency**: `pub_semver` (version comparison) and already present `shared_preferences`, `package_info_plus`.

## Why

After an update, users open the app and nothing tells them what's new. Shipped features and fixed bugs stay in the shadow. Show them as a list on first open after an update, and the user who reported that bug or asked for that feature knows you listened.

## Where

No changelog exists in the app. Search confirmed no `changelog`, `whats_new`, `last_seen_version`, or `release_notes` usage under `lib/`.

Integration point: `lib/main.dart` initializes SharedPreferences and PackageInfo; preferences are loaded there. A changelog cubit/notifier can be initialized after `runApp` or in the root widget.

## The fix

Add a versioned changelog map (local const) plus `unseenChanges()` using `pub_semver`. Track last seen version in SharedPreferences. On app open, if last seen != current and not first install, emit changes and show a modal/dialog. Mark seen on dismiss.

## Steps

1. Add dependency `pub_semver` to pubspec.yaml and run `flutter pub get`.
2. Create `lib/core/changelog/changelog.dart` with:
   - `Language` enum (en, es).
   - `_changelog` map version -> language -> list of strings.
   - `unseenChanges({lastSeen,current,language})`.
3. Create `lib/core/changelog/changelog_provider.dart` (Riverpod) or a simple service using SharedPreferences + PackageInfo to compute unseen changes on startup.
4. In `MaterialApp` root or main, initialize and if changes non-empty show a dialog/AlertDialog listing them, then mark seen.
5. Add l10n? Changelog strings can be plain Dart const lists; keep simple.

## Check it

`flutter analyze` exits clean. `flutter test` passes. Grep `last_seen_version` in `lib/` returns >0.

## Don't touch

- Existing preferences schema/version.
- No refactors beyond changelog.

## STOP if

- `pub_semver` not resolvable.
- Codebase moved on.

## When you're done

Tell developer: app now shows a "What's new" dialog on first open after an update; open app after version bump to see it.
