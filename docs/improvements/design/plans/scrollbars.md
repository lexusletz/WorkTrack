# Fix: No scrollbars on vertical scrollables

> Follow steps.

- **Link**: https://flutterpro.design/details/md/scrollbars
- **Needs new dependency**: none

## Why

A scrollbar shows the user where they are in the list and how much is left.

## Where

`lib/features/dashboard/widgets/day_editor_panel.dart` and `lib/features/preferences/widgets/preferences_form.dart` — vertical scrollables without scrollbar.

## The fix

Wrap each SingleChildScrollView with Scrollbar.

## Steps

1. In day_editor_panel.dart, wrap SingleChildScrollView with Scrollbar.
2. In preferences_form.dart, same.
3. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -c "Scrollbar" lib/features/dashboard/widgets/day_editor_panel.dart` → 1.

## Don't touch

- Other files.

## STOP if

- Code moved.

## When you're done

Tell developer: scrollables now show scrollbars.
