# Fix: Numbers jump as they change

> Follow steps.

- **Link**: https://flutterpro.design/details/md/tabular-figures
- **Needs new dependency**: none

## Why

Digits have different widths in most fonts, so a timer or counter jumps around as it changes. Tabular figures make every digit the same width.

## Where

`lib/features/dashboard/widgets/amounts_section.dart` and `accumulated_section.dart` display changing numbers without tabularFigures.

## The fix

Add `fontFeatures: [FontFeature.tabularFigures()]` to TextStyles of changing numbers.

## Steps

1. In amounts_section.dart, add fontFeatures to number TextStyles.
2. In accumulated_section.dart, same.
3. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -c "tabularFigures" lib/features/dashboard/widgets/amounts_section.dart` → 1.

## Don't touch

- Other files.

## STOP if

- Code moved.

## When you're done

Tell developer: numbers no longer jump.
