# Fix: Scrollable lists covered by system nav bar (remaining SafeArea)

> Follow steps.

- **Link**: https://flutterpro.design/details/md/safe-area-replacement
- **Needs new dependency**: none

## Why

SafeArea shrinks scroll viewport; bottom padding should be dynamic.

## Where

`lib/features/preferences/preferences_screen.dart:49` and `lib/features/dashboard/dashboard_screen.dart:15` — `body: SafeArea(...)`.

## The fix

Replace SafeArea with dynamic bottom padding using BottomPadding (already exists in lib/core/widgets/bottom_padding.dart).

## Steps

1. In preferences_screen.dart, replace SafeArea with Padding bottom: BottomPadding.of(context), or add BottomPadding inside scroll.
2. In dashboard_screen.dart, same.
3. Run analyze/tests.

## Check it

`flutter analyze` clean.

## Don't touch

- Other files.

## STOP if

- Code moved.

## When you're done

Tell developer: bottom padding dynamic.
