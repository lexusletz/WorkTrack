## What

<!-- What changed? -->

## Why

<!-- Why is this change needed? Link the issue if applicable (e.g. Closes #123). -->

## How to test

<!-- Steps to verify the change locally. -->

## Checklist

- [ ] `./tool/verify.sh` passes locally
- [ ] If UI/text changed: strings updated in both ARBs (`app_en.arb` + `app_es.arb`) and `flutter gen-l10n` output committed
- [ ] No hand-edited generated l10n files / no hand-edited `version.json`
- [ ] For UI changes: follows app colors (`lib/core/theme/app_theme.dart`) and Figma/design rules in `AGENTS.md`
- [ ] CI (`ci` check: verify + debug APK build + dependency review) is green
