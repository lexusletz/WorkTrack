# Fix: Material tap effects clash with custom design

> Follow steps.

- **Link**: https://flutterpro.design/details/md/strip-material-tap-effects
- **Needs new dependency**: none

## Why

Material widgets ripple and glow on tap by default, and in an app with a custom design language those effects clash with it.

## Where

`lib/core/theme/app_theme.dart:22-27` — ThemeData has no splashFactory/NoSplash/overlayColor.

## The fix

Set `splashFactory: NoSplash.splashFactory` and transparent splash/highlight/hover/focus colors in ThemeData.

## Steps

1. Edit AppTheme.build to include those properties.
2. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -c "NoSplash" lib/core/theme/app_theme.dart` → 1.

## Don't touch

- Other files.

## STOP if

- Code moved.

## When you're done

Tell developer: Material tap effects stripped.
