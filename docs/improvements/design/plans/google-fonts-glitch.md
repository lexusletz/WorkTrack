# Fix: Google Fonts swap on first load

> Follow steps.

- **Link**: https://flutterpro.design/details/md/google-fonts-glitch
- **Needs new dependency**: none

## Why

google_fonts downloads fonts on first use, so on a fresh install users see text in the default font for a split second before it swaps to yours.

## Where

`lib/core/theme/app_theme.dart:3` uses google_fonts. `lib/main.dart` runApp without preloading.

## The fix

Await `GoogleFonts.pendingFonts([...])` before runApp, specifying weights used (Geologica 400,500,700).

## Steps

1. In main.dart, after binding init and before runApp, add:
   await GoogleFonts.pendingFonts([
     GoogleFonts.geologica(fontWeight: FontWeight.w400),
     GoogleFonts.geologica(fontWeight: FontWeight.w500),
     GoogleFonts.geologica(fontWeight: FontWeight.w700),
   ]);
2. Import google_fonts in main.dart.
3. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -c "pendingFonts" lib/main.dart` → 1.

## Don't touch

- Other init.

## STOP if

- Code moved.

## When you're done

Tell developer: fonts preload so no swap.
