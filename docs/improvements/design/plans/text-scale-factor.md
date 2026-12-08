# Fix: Text can break layouts at high scale

> Follow steps.

- **Link**: https://flutterpro.design/details/md/text-scale-factor
- **Needs new dependency**: none

## Why

Some users increase device text size; high scales overflow layouts. Limit textScaler app-wide.

## Where

`lib/main.dart` MaterialApp.builder doesn't set textScaler.

## The fix

In builder, wrap child with MediaQuery copyWith textScaler clamped (e.g. 1.0-1.3).

## Steps

1. Add a top-level, testable helper next to `WorkTrackApp`:

   ```dart
   /// Clamps the system text scale to 1.0–1.3 so layouts stay readable.
   TextScaler clampAppTextScaler(TextScaler systemScaler) =>
       systemScaler.clamp(minScaleFactor: 1.0, maxScaleFactor: 1.3);
   ```

   and edit the builder to:

   ```dart
   return MediaQuery(
     data: MediaQuery.of(context).copyWith(
       textScaler: clampAppTextScaler(MediaQuery.textScalerOf(context)),
     ),
     child: PreferencesListener(child: child ?? SizedBox.shrink()),
   );
   ```

   > **Why not `TextScaler.linear(1.0).clamp(...)`?** That clamps a fixed
   > 1.0 scaler, and `1.0.clamp(1.0, 1.3)` is still exactly 1.0. The result
   > ignores the system text-size setting and disables scaling app-wide
   > (the opposite of the goal). Always clamp the scaler the platform
   > provides, i.e. `MediaQuery.textScalerOf(context)`.
2. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -n "clampAppTextScaler" lib/main.dart` → the helper definition plus exactly one call site. `flutter test test/core/theme/text_scaling_test.dart` passes.

## Don't touch

- Other files.

## STOP if

- Code moved.

## When you're done

Tell developer: text scaling capped.
