# Fix: No haptic feedback on key moments

> Follow steps.

- **Link**: https://flutterpro.design/details/md/haptic-feedback
- **Needs new dependency**: none (use flutter/services HapticFeedback)

## Why

The app feels flat when taps and results happen in silence. A subtle haptic vibration on a tab switch, successful submit or error makes the app feel responsive.

## Where

No HapticFeedback anywhere in lib. Key moments: MonthNavigator arrows, preferences save.

## The fix

Add `HapticFeedback.lightImpact()` (or selectionClick) to those moments.

## Steps

1. Import flutter/services in month_navigator.dart and preferences providers.
2. In MonthNavigator chevrons onPressed, call HapticFeedback.lightImpact().
3. In savePreferences, call HapticFeedback.lightImpact() on success.
4. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -c "HapticFeedback" lib/features/dashboard/widgets/month_navigator.dart` → 1.

## Don't touch

- Other files.

## STOP if

- Code moved.

## When you're done

Tell developer: key moments now vibrate subtly.
