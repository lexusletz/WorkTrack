# Fix: Taps on padding/gaps do nothing

> Follow steps.

- **Link**: https://flutterpro.design/details/md/gesture-detector-hit-area
- **Needs new dependency**: none

## Why

By default GestureDetector only takes taps on what its child paints, so padding and gaps do nothing. The whole box should take the tap.

## Where

`lib/features/dashboard/widgets/day_cell.dart:36`, `dashboard_header.dart:40`, `preferences_header.dart:12` — GestureDetectors without behavior.

## The fix

Add `behavior: HitTestBehavior.opaque` (or translucent) to each GestureDetector.

## Steps

1. Add behavior to each GestureDetector.
2. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -c "HitTestBehavior.opaque" lib/features/dashboard/widgets/day_cell.dart` → 1.

## Don't touch

- Other files.

## STOP if

- Code moved.

## When you're done

Tell developer: whole GestureDetector area tappable.
