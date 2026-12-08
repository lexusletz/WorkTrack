# Fix: Scrollable lists get covered by the system navigation bar

> Follow steps in order. Run every check.

- **Link**: https://flutterpro.design/details/md/safe-area-replacement
- **Needs new dependency**: none

## Why

The last item of scrollable lists gets obscured by the system navigation bar. Leave space as tall as that bar at the end of the list so the last item has breathing room against the bar.

## Where

`lib/features/dashboard/widgets/day_editor_panel.dart` (~line 111) — `SingleChildScrollView` wrapping a `Column`.

`lib/features/preferences/widgets/preferences_form.dart` (~line 67) — `SingleChildScrollView` wrapping a `Column`.

## The fix

Create `lib/core/widgets/bottom_padding.dart` with `BottomPadding` widget and static `of(context, {minimum})`. Add it as last child in each Column, and/or set `padding: EdgeInsets.only(bottom: BottomPadding.of(context))` on the scrollable.

## Steps

1. Create `lib/core/widgets/bottom_padding.dart` with BottomPadding as in article.
2. In day_editor_panel.dart SingleChildScrollView, add `const BottomPadding()` as last child of Column (or set padding bottom).
3. In preferences_form.dart, same.
4. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -c "BottomPadding" lib/features/dashboard/widgets/day_editor_panel.dart` → 1. Same for preferences_form.dart.

## Don't touch

- Calendar grid (GridView) not in scan? Actually calendar grid uses NeverScrollable; skip.

## STOP if

- Code moved.

## When you're done

Tell developer: scrollable lists now have breathing room above system nav bar.
