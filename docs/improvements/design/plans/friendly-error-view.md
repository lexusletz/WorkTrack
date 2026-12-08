# Fix: Grey box when a widget breaks

> Follow steps.

- **Link**: https://flutterpro.design/details/md/friendly-error-view
- **Needs new dependency**: none

## Why

When a widget fails to build, users see an empty grey box in release. Show a friendly "Something went wrong" in the app's own colors instead.

## Where

No ErrorWidget.builder in lib/main.dart.

## The fix

Add FriendlyErrorView (copy from article) in lib/core/widgets/friendly_error_view.dart and set ErrorWidget.builder before runApp.

## Steps

1. Create file with FriendlyErrorView class (as article).
2. In main.dart before runApp: ErrorWidget.builder = (details) => FriendlyErrorView(details: details);
3. Import file.
4. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -c "ErrorWidget.builder" lib/main.dart` → 1.

## Don't touch

- Other files.

## STOP if

- Code moved.

## When you're done

Tell developer: broken widgets now show friendly view.
