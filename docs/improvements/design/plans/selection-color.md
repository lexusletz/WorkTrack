# Fix: Text selection uses default colors

> Follow steps in order.

- **Link**: https://flutterpro.design/details/md/selection-color
- **Needs new dependency**: none

## Why

MaterialApp applies default tinted colors for text selection in inputs. Match them to your brand colors instead.

## Where

`lib/core/theme/app_theme.dart:22-27` — `ThemeData` has no `textSelectionTheme`.

## The fix

Add `textSelectionTheme: TextSelectionThemeData(...)` to `ThemeData.build`, using primary brand color with opacity for selection, full color for handle and cursor.

## Steps

1. Edit `lib/core/theme/app_theme.dart` build to include textSelectionTheme.
2. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -c "textSelectionTheme" lib/core/theme/app_theme.dart` → 1.

## Don't touch

- Other theme properties.

## STOP if

- Code moved.

## When you're done

Tell developer: text selection now uses brand green colors.
