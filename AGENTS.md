# AGENTS.md

WorkTrack is a Flutter (Dart 3.14+, Flutter 3.47+) income/hour tracker. Android + iOS; the in-app updater only works on Android. Data is local-first: worklogs in Hive, settings in SharedPreferences, with an optional (and often unreachable) remote prefs server. `permission_handler` 13.1.1 requires Dart 3.12+ and Flutter >=3.44; CI is pinned to Flutter 3.50.1 to validate the Android toolchain.

## Commands

- `flutter pub get`
- `flutter test` — full suite (currently all pass)
- `flutter test test/core/forecast/forecast_engine_test.dart` — one file
- `flutter test <file> --plain-name "substring"` — one test
- `flutter gen-l10n` — required after editing `lib/l10n/app_*.arb`
- `flutter analyze` and `flutter test` are the CI gates; run both before finishing. `flutter analyze` must exit 0.

CI (`/.github/workflows/ci.yml`) runs on PRs/pushes to `main`: it executes `./tool/verify.sh` (pub get, l10n drift, `flutter analyze`, `flutter test`), checks release metadata (`tool/check-release-version.sh version`), and builds a debug Android APK (uploaded as an artifact). Release publishing runs only on `v*` tags via `.github/workflows/release.yml` (preflight + signed release APK + GitHub release + `version.json` auto-commit). Release APK builds and `version.json` updates happen only on `v*` tags.

`flutter analyze` must exit 0 with no issues. `lib/l10n/app_localizations*.dart` is excluded from analysis via `analysis_options.yaml` and must not be hand-edited (regenerate with `flutter gen-l10n`).

## Automation

- `./tool/verify.sh` is the single verification gate (`pub get`, l10n drift, `flutter analyze`, `flutter test`); it must exit 0 before any PR.
- `/issue <n>`, `/issue-review <n>`, `/issue-next` are OpenCode commands backed by the `.opencode/skills/issue-delivery/` skill (issue → branch → implementation → verification → PR). The agent never merges PRs.

## Workflow (mandatory)

- For any feature/fix/refactor: always use subagents in order: architect → developer → tester → reviewer. Do not implement everything yourself.
- Never claim success without tester + analyzer verification.

## Architecture

- Entrypoint `lib/main.dart` loads SharedPreferences, the Hive box `worklogs` (adapter `WorkLogAdapter`, typeId `0`), and PackageInfo, then overrides `sharedPrefsProvider`, `worklogBoxProvider`, `packageInfoProvider`. Those providers throw `UnimplementedError` if not overridden, so every test/widget touching them must supply an override.
- `lib/core/*` is feature-agnostic logic; `lib/features/*` is UI + feature state. State management is Riverpod 3 (`AsyncNotifier`, `Notifier`, `Provider`).
- `StateProvider` comes from `package:flutter_riverpod/legacy.dart`; import legacy only where a `StateProvider`/`StateNotifier` is genuinely used.
- Preferences loading is remote-first with local fallback; saving is local-first. A remote failure must return `Ok(PreferencesSaveStatus.remoteFailed)` and still let the screen close. `PreferencesSaveStatus` is rendered globally by `PreferencesListener` (wired in `MaterialApp.builder`) through the global `scaffoldMessengerKey` — don't show save-status SnackBars locally.
- Local settings are stored under SharedPreferences key `settings.v1`. Bump the key/version when changing the `Preferences` schema.
- Worklog keys are `yyyy-MM-dd` from local `DateTime`; never timezone-shift them. `WorkLog` equality includes `DateTime`. The dashboard is backed by Hive `watch()` via `worklogsForMonthProvider`.
- `ForecastEngine.compute(...)` is a pure static function (no IO). It iterates every day of the month; future days with a logged `0` count as non-working days, so the total is not `target - accumulated` in general.
- Use `package:material_ui/material_ui.dart` and `package:cupertino_ui/cupertino_ui.dart`, **not** `flutter/material.dart` / `flutter/cupertino.dart`. These are the Flutter 3.50 split widget packages. `flutter/foundation.dart`, `flutter/widgets.dart`, `flutter/services.dart` are still imported directly. `cupertino_ui` is currently only a transitive dependency of `material_ui`; declare it in `pubspec.yaml` before importing it directly.
- `RemotePreferencesDataSource` takes its URL from `--dart-define=REMOTE_PREFERENCES_URL` (default empty = remote sync disabled); there is no server in this repo, so offline/`remoteFailed` is the normal path.
- `AppDateUtils.getFormattedDate` accepts an optional `locale` parameter (falls back to `es`); pass the active locale when reusing it in localized surfaces.
- `UpdaterRepository` reads `version.json` from GitHub `main`. Keep its `version` in sync with `pubspec.yaml` (`1.1.0+19` ↔ `v1.1.0`); Android `versionName`/`versionCode` derive from pubspec.
- Lint: `prefer_relative_imports` — use relative imports inside `lib/` (tests use `package:worktrack/...`). Analyzer excludes `build/`, `android/`, `ios/`, `macos/`.
- Android toolchain baseline: AGP `9.3.1`, Gradle `9.5.0`, KGP `2.4.20` (see `android/settings.gradle.kts` and `android/gradle/wrapper/gradle-wrapper.properties`), verified with Flutter `3.50.1`. Don't downgrade: Flutter fails below AGP `9.1.1` / Gradle `9.3.1` / KGP `2.4.10`, and these three move together (Gradle `9.3.1` does not support AGP `9.3.1`). Regenerating `android/` (`flutter create .`) reverts both the `compileSdk` pin and these toolchain versions, so re-apply them if you ever regenerate. `android/app/build.gradle.kts` pins `compileSdk = 37` on purpose while `flutter.compileSdkVersion` is still 36, because `flutter_local_notifications` 23.0.4, `permission_handler_android` 14.1.1 and `androidx.core:core(-ktx)` 1.19.0 require API 37; reevaluate when Flutter raises its `CompileSdkVersion` to 37. `targetSdk` stays on `flutter.targetSdkVersion` (36) because bumping it changes runtime behavior and is tracked separately in `TODOS.md`.

## Testing

- There is no mocking package. Fakes are hand-written classes implementing the repository interfaces; use `ProviderContainer(overrides: ...)`.
- Widget tests that mount `AppFooter` must override `packageInfoProvider` (and usually `preferencesRepositoryProvider`).
- To reproduce production wiring in widget tests, use the global `scaffoldMessengerKey`, `AppLocalizations.localizationsDelegates`, and wrap `MaterialApp.builder` with `PreferencesListener` (see `test/features/preferences/preferences_screen_save_test.dart`).
- `PreferencesScreen` watches `preferencesProvider` and mounts `PreferencesForm` only once it `hasValue` (pending load → spinner, error → retry panel). In tests, either resolve the load before pushing (or `await container.read(preferencesProvider.future)`), or pump without `pumpAndSettle` while the spinner is visible.

## Design (Figma)

- All design work lives in a single Figma file named after the project: **WorkTrack** (fileKey `MI2XOVO2cQuCDjz8srx4AU`). Do not create new Figma files per feature.
- The file has exactly **two pages**: `Components` and `Screens`. Within each page, group content in Figma **sections** — components by family (Inputs, Navigation & Actions, Lists, …) and screens by flow/feature (e.g. `Hourly rate flow`).
- Designs are created with the Figma MCP and must use **only the app's colors** (`lib/core/theme/app_theme.dart`, `lib/core/widgets/app_button.dart`). Do not introduce reference-image colors.
- Design work is done by the `flutter-ui-ux-designer` agent. Designs are validated by the user before any code is written; implementation then follows the usual architect → developer → tester → reviewer flow.

## Conventions

- Conventional commits (`fix(scope): ...`, `feat: ...`). Branches are `<github-issue-number>-<slug>`; PRs target `main`.
- Locales are `en` + `es`. Add entries to both ARBs (`app_en.arb` is the template and carries `@...` descriptions), then run `flutter gen-l10n`; generated `lib/l10n/app_localizations*.dart` files are committed.
- Release flow is tag-driven: tag `vX.Y.Z` on `main` → the release workflow builds the APK, verifies its signature, generates the release notes, creates the GitHub release and uploads the APK, then writes `version.json` and auto-commits it to `main`. Don't manually edit `version.json` outside that flow.
- Android releases are signed with the project's own keystore, never the debug key; the release workflow fails on purpose when the signing secrets are missing. Keystore generation, `android/key.properties`, CI secrets, fingerprint, backups and the v1.1.0 signature change are documented in [`docs/release-signing.md`](docs/release-signing.md).
- `TODOS.md` tracks known TODOs/FIXMEs (Spanish descriptions); check it before re-reporting known issues.
