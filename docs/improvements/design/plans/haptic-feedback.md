# Fix: No haptic feedback on key moments

> Follow steps.

- **Link**: https://flutterpro.design/details/md/haptic-feedback
- **Needs new dependency**: none (use flutter/services HapticFeedback)

## Why

The app feels flat when taps and results happen in silence. A subtle haptic vibration on a tab switch, successful submit or error makes the app feel responsive.

## Where

Haptics are partially wired already:

- **Done**: preferences save success — `HapticFeedback.lightImpact()` in
  `lib/core/preferences/providers/preferences_providers.dart:71` (step 3).
- **Done**: recoverable errors — `HapticFeedback.mediumImpact()` in
  `lib/core/widgets/friendly_error_view.dart:37`.
- **Pending**: the MonthCalendar month arrows
  (`lib/features/dashboard/widgets/month_calendar.dart`), still silent.

## The fix

Add `HapticFeedback.lightImpact()` (or selectionClick) to those moments.

## Steps

1. Import flutter/services in month_calendar.dart. ⬜ Pending (the preferences
   providers already import it for step 3).
2. In MonthCalendar chevrons onPressed, call HapticFeedback.lightImpact().
   ⬜ Pending.
3. In savePreferences, call HapticFeedback.lightImpact() on success. ✅ Done
   (`preferences_providers.dart:71`, guarded with `.catchError((_) {})` so a
   platform without haptics cannot break the save).
4. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -c "HapticFeedback" lib/features/dashboard/widgets/month_calendar.dart` → `0` today, `1` once step 2 is done.

## Don't touch

- Other files.

## STOP if

- Code moved.

## When you're done

Tell developer: key moments now vibrate subtly.
