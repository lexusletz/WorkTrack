# Fix: Status bar tap doesn't scroll to top on iOS

> Follow steps.

- **Link**: https://flutterpro.design/details/md/statusbar-tap-scroll
- **Needs new dependency**: none

## Why

Tapping the status bar scrolls the page to the top; native to iOS. A custom ScrollController breaks it unless wrapped in PrimaryScrollController.

## Where

`lib/features/preferences/preferences_screen.dart:18` — `_scrollController = ScrollController()` used in SingleChildScrollView without PrimaryScrollController.

## The fix

Wrap the scrollable with `PrimaryScrollController(controller: _scrollController, child: ...)`.

## Steps

1. In preferences_screen build, wrap SingleChildScrollView (or the Expanded) with PrimaryScrollController.
2. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -c "PrimaryScrollController" lib/features/preferences/preferences_screen.dart` → 1.

## Don't touch

- Other files.

## STOP if

- Code moved.

## When you're done

Tell developer: status bar tap scrolls to top.
