# Android release signing

WorkTrack releases for Android must be signed with the project's own keystore, not the
Android debug key. Android only installs an update when it is signed with the same
certificate as the installed app, so this keystore is the long-lived identity of the
app: losing it means installed users can never receive an update again.

Everything below lives outside the repository on purpose. `android/key.properties` is
ignored by `android/.gitignore`, and the keystore must never be committed, attached to
a release or uploaded as a CI artifact.

## Current signing identity

| Item | Value |
| --- | --- |
| Keystore | `~/keystores/worktrack-release.jks` (JKS) |
| Alias | `worktrack` |
| Key | RSA 4096, signed with SHA-256 |
| Password file | `~/keystores/worktrack-release.pw` |
| Certificate SHA-256 | `81:E5:83:8A:45:31:39:62:40:B9:0B:D1:C3:8E:7C:A5:9D:B3:6A:30:65:5F:E4:1F:79:FA:83:49:94:5E:5D:95` |
| First signed release | v1.1.0 (build 19) |

`CN=WorkTrack` is part of the certificate and is enforced by CI. Releases up to
v1.0.17 were built with the Android debug key, so their signature is different (see
[7. Signature history](#7-signature-history)).

## 1. Create or restore the keystore

Restore the backup first if one exists. Only generate a new keystore when this is the
very first setup or the key is known to be lost; a new key starts a new signing
identity (see [7. Signature history](#7-signature-history)).

Create the password file first. This project uses the **same password for the JKS
store and the key entry**, so one file feeds both `storePassword` and `keyPassword`:

```bash
mkdir -p ~/keystores
chmod 700 ~/keystores
(umask 077; openssl rand -hex 32 > ~/keystores/worktrack-release.pw)
chmod 600 ~/keystores/worktrack-release.pw
```

A hex password avoids the `Properties` escaping problems described in section 2.
Never commit or share this file.

Then generate the keystore:

```bash
keytool -genkeypair \
  -keystore ~/keystores/worktrack-release.jks \
  -storetype JKS \
  -alias worktrack \
  -keyalg RSA \
  -keysize 4096 \
  -sigalg SHA256withRSA \
  -validity 10000 \
  -dname "CN=WorkTrack, OU=Mobile, O=lexusletz, C=ES"
chmod 600 ~/keystores/worktrack-release.jks
```

Paste the contents of `~/keystores/worktrack-release.pw` when `keytool` asks for the
store password and again for the key password (do not put it in shell history). This
project intentionally uses the same value for both; do not set a separate key
password. Keep the alias and the JKS store type: the keystore is referenced by
`android/key.properties`. `CN=WorkTrack` is required because CI rejects any
certificate without it.

A newly generated key has a different SHA-256 fingerprint; update the table above if
the keystore is ever replaced.

Check the fingerprint and compare it with the table above:

```bash
keytool -list -v -keystore ~/keystores/worktrack-release.jks -alias worktrack \
  | grep -E 'Alias name|SHA256:'
```

## 2. `android/key.properties`

`android/app/build.gradle.kts` reads `android/key.properties` (the Gradle root project
is `android/`). A relative `storeFile` is resolved from `android/`; CI uses an absolute
path in `$RUNNER_TEMP`.

```properties
storeFile=/Users/<you>/keystores/worktrack-release.jks
storePassword=<from ~/keystores/worktrack-release.pw>
keyAlias=worktrack
keyPassword=<from ~/keystores/worktrack-release.pw>
```

`storePassword` and `keyPassword` must match: this project uses one password for
both. JKS itself can keep them separate, but the CI secrets and these docs assume a
single value.

**Password caveat:** Java `Properties` treats `\` as an escape character and strips
leading whitespace after `=`. A password containing a backslash or starting with
spaces will not round-trip through `android/key.properties` (and could silently get
truncated). Use the hex value from `openssl rand -hex 32`; if you must use another
password, avoid backslashes and leading spaces. Do not quote the values in the file.

```bash
chmod 600 android/key.properties
```

Do not read, print, copy or commit this file. It is already ignored by git; verify with
`git check-ignore -v android/key.properties` if the ignore rules ever change.

## 3. GitHub Actions secrets

The release workflow (`.github/workflows/release.yml`) needs four repository secrets:

| Secret | Content |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Base64 of the `.jks` file |
| `ANDROID_KEYSTORE_PASSWORD` | Store password |
| `ANDROID_KEY_ALIAS` | `worktrack` |
| `ANDROID_KEY_PASSWORD` | Key password |

Set them from files instead of `--body "$(cat ...)"`, which leaks the value into
your shell history and process list:

```bash
umask 077
tmp="$(mktemp)"

base64 < ~/keystores/worktrack-release.jks | tr -d '\n' > "$tmp"
gh secret set ANDROID_KEYSTORE_BASE64 < "$tmp"

printf 'worktrack\n' > "$tmp"
gh secret set ANDROID_KEY_ALIAS < "$tmp"

rm -f "$tmp"
gh secret set ANDROID_KEYSTORE_PASSWORD < ~/keystores/worktrack-release.pw
gh secret set ANDROID_KEY_PASSWORD < ~/keystores/worktrack-release.pw
```

The release job validates that all four secrets are non-empty before writing
`android/key.properties`; a missing alias or password fails the run just like a
missing keystore.

On tag builds the workflow decodes the keystore into
`$RUNNER_TEMP/worktrack-release.jks`, writes `android/key.properties` with `printf`,
builds, and deletes both files in an `always()` step.

## 4. How the build picks the signing key

- `android/key.properties` exists: `release` uses the project's keystore.
- It does not exist (fresh clone, pull request): `release` falls back to the debug key
  so the build still works locally.
- `-PrequireReleaseSigning=true` (or `ORG_GRADLE_PROJECT_requireReleaseSigning=true`)
  without `key.properties`: the build fails with a `GradleException`. The tag workflow
  always sets it, so the release workflow can never publish a debug-signed APK.

If you build a release locally without the keystore, treat the APK as a debug artifact
and do not distribute it.

## 5. Verify a build

```bash
build_tools="$(ls -d "${ANDROID_HOME:-$HOME/Library/Android/sdk}"/build-tools/* | sort -V | tail -n 1)"
"$build_tools/apksigner" verify --print-certs build/app/outputs/apk/release/app-release.apk
"$build_tools/aapt2" dump badging build/app/outputs/apk/release/app-release.apk | head -n 1
```

Expected: `Signer #1 certificate DN: CN=WorkTrack` (not `CN=Android Debug`) and the
`versionCode`/`versionName` from `pubspec.yaml` (for v1.1.0: `19` / `1.1.0`). CI also
compares the certificate SHA-256 digest with
`81e5838a4531396240b90bd1c38e7ca59db36a30655fe41f79fa8349945e5d95`; a different key
fails the release even if the common name still says `CN=WorkTrack`.

## 6. Backups are mandatory

- Keep at least two copies of `worktrack-release.jks` **and** its password: one in a
  password manager or encrypted volume, one offline (encrypted disk/USB).
- The password alone is useless without the keystore, and the keystore alone is
  useless without the password.
- If the key is lost, every installed copy of the app is stuck on its current version.
  Recovering means uninstalling and installing a build signed with a new key, which
  deletes the local Hive worklogs and SharedPreferences settings except for whatever
  Android Auto Backup may restore (see the next point). There is no migration path.
- WorkTrack does not implement its own backup or export. `android:allowBackup` is not
  set in the manifest, so Android defaults it to `true`: on some devices, with a
  Google account and a successful backup, Android Auto Backup may restore part of
  the Hive/SharedPreferences data after a reinstall. Do not rely on it—the backup
  can be stale, disabled, unavailable, or excluded by the distributor—and tell users
  to note their hours and hourly rate before uninstalling.
- Never rotate this key casually. A new keystore is a new signing identity.

## 7. Signature history

| Versions | Signature |
| --- | --- |
| ≤ v1.0.17 | Android debug key generated by the CI runner (`CN=Android Debug`) |
| ≥ v1.1.0 | WorkTrack keystore (`CN=WorkTrack`) |

Debug keys are not stable, so v1.1.0 cannot be installed over an older release:
Android rejects it with `INSTALL_FAILED_UPDATE_INCOMPATIBLE`. Users have to uninstall
the old app first, which deletes the local data (Hive worklogs and SharedPreferences
settings). v1.1.0 release notes state this explicitly; keep the warning when writing
future notes that mention the migration. The in-app updater cannot deliver this
warning to an installed 1.0.17 build: the dialog comes from the old build, and the
install it triggers fails on the signature check, so
`docs/release-notes/v1.1.0.md` is the only channel that reaches those users.

## 8. Release checklist

1. Bump `version:` in `pubspec.yaml` (`X.Y.Z+N`).
2. Add the same version to `lib/core/changelog/changelog.dart` in English and Spanish.
3. If users must do something before updating (like the v1.1.0 reinstall), add
   `docs/release-notes/vX.Y.Z.md`; `tool/release-notes.sh` places it first under
   "Upgrade notes" in the GitHub release body, before the list of changes.
4. Run `./tool/verify.sh` and commit/push `main`.
5. Tag and push: `git tag vX.Y.Z && git push origin vX.Y.Z`.

The release workflow (`.github/workflows/release.yml`, triggered only by `v*` tags) runs a preflight that validates the tag format, confirms the tag (without the leading `v`) matches `pubspec.yaml`, confirms `lib/core/changelog/changelog.dart` contains the version entry, confirms the tagged commit is an ancestor of `origin/main`, and rejects tags older than the current version on `origin/main`.

The workflow separates the build and publishing trust boundaries. The build job has `contents: read`, does not persist checkout credentials, runs verification and the tag guard, and receives the four signing secrets only in its signing configuration step. It verifies the APK signature and stages only the signed named APK and `RELEASE_NOTES.md` as a 30-day artifact. The publisher is the only job with `contents: write`; it performs no Flutter setup, verification, build, or project scripts. It downloads that exact artifact, rechecks that the tag is still an ancestor of `origin/main` and matches the current `main` pubspec version before creating the GitHub Release, then repeats the workflow-owned freshness check before generating and committing only `version.json` to `main`. The GitHub Release remains ahead of the version-file commit. Do not edit `version.json` by hand.

External GitHub Actions used by CI, release publishing, and the shared toolchain setup are pinned to full commit SHAs with their upstream release tags in comments. Dependabot maintains those mappings and proposes action updates.

## 9. Roll back a failed release

The workflow creates the GitHub release before committing `version.json`, so a
failure after the release step can leave a published release with no version bump.
Do not move the tag: delete the release and the tag, fix the cause, and tag the same
commit again.

```bash
# Deletes the release and its remote tag.
gh release delete vX.Y.Z --yes --cleanup-tag

# Only if the tag still exists locally; the remote tag was removed above.
git tag -d vX.Y.Z || true
git push origin :refs/tags/vX.Y.Z || true

# After fixing the cause:
git tag vX.Y.Z
git push origin vX.Y.Z
```

If the `version.json` commit already landed on `main`, revert that commit before
retrying so the next run starts from a clean tree. If only the release step failed,
the tag can stay and you can re-run the workflow, but prefer deleting the partial
release first to avoid stale assets.

## 10. Toolchain pin and regenerating `android/`

CI pins Flutter `3.50.1` (shared setup in `.github/actions/setup-worktrack/action.yml`, used by `.github/workflows/ci.yml` and `.github/workflows/release.yml`) instead of tracking `stable`.
The Android toolchain baseline — AGP `9.3.1`, Gradle `9.5.0`, KGP `2.4.20` and
`compileSdk = 37` — is validated with that exact version. Bump all of them together
and re-verify the release build.

Running `flutter create .` regenerates `android/` and reverts project-specific
changes. After doing that, re-apply:

- `compileSdk = 37` and the toolchain versions above.
- The signing block at the top of `android/app/build.gradle.kts` and its
  `hasReleaseSigning` / `requireReleaseSigning` logic.
- The `INTERNET` permission in `android/app/src/main/AndroidManifest.xml`.
- That `android/.gitignore` still ignores `key.properties` and `*.jks`.

Then rebuild a release and confirm `apksigner verify --print-certs` still reports
`CN=WorkTrack`.
