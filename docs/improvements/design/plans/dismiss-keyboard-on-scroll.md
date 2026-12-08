# Fix: Keyboard stays open while scrolling

> Follow steps.

- **Link**: https://flutterpro.design/details/md/dismiss-keyboard-on-scroll
- **Needs new dependency**: none

## Why

The user finishes typing and scrolls to see the rest, but the keyboard stays covering half the screen. Scrolling means they're done with the field, so close it for them.

## Where

`lib/features/dashboard/widgets/day_editor_panel.dart` and `lib/features/preferences/widgets/preferences_form.dart` — scrollables with text fields, no `keyboardDismissBehavior`.

## The fix

Set `keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag` on each SingleChildScrollView.

## Steps

1. In day_editor_panel.dart, add keyboardDismissBehavior to SingleChildScrollView.
2. In preferences_form.dart, same.
3. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -c "keyboardDismissBehavior" lib/features/dashboard/widgets/day_editor_panel.dart` → 1.

## Don't touch

- Other files.

## STOP if

- Code moved.

## When you're done

Tell developer: scrolling now dismisses keyboard.
