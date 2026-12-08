# Fix: Date displayed in raw format

> Follow steps.

- **Link**: https://flutterpro.design/details/md/format-date-times
- **Needs new dependency**: none

## Why

`2016-06-24 14:44:00.000` is what DateTime prints, and no user should read a date like that. Show `24 July 2016, 14:44` instead, in the user's language.

## Where

`lib/core/utils/date_utils.dart` — `getFormattedDate` hand-builds string with padLeft and hardcoded es locale.

## The fix

Use DateFormat with locale parameter. Modify getFormattedDate to accept locale or use Localizations. Keep weekday.

## Steps

1. Change signature to `getFormattedDate(DateTime date, {String? locale})` and use DateFormat('d.MM.yyyy • EEE', locale ?? 'es').format(date).toUpperCase for weekday? Keep existing format style but localized.
2. Update caller in day_editor_panel to pass locale.
3. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -c "DateFormat" lib/core/utils/date_utils.dart` → 1.

## Don't touch

- Other files.

## STOP if

- Code moved.

## When you're done

Tell developer: date now localized.
