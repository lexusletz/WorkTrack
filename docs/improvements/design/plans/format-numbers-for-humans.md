# Fix: Raw number shown for computed hourly rate

> Follow steps.

- **Link**: https://flutterpro.design/details/md/format-numbers-for-humans
- **Needs new dependency**: none (intl already)

## Why

A raw number is hard to read. Users expect numbers the way their region writes them.

## Where

`lib/features/preferences/hourly_rate_flow/calculator_form_step.dart:65` — `Text('${l10n.computedRateLabel}: ${_computed!.toStringAsFixed(2)}')`.

## The fix

Use `NumberFormat` from intl. Add extension `humanizedCurrency` or simply `NumberFormat.simpleCurrency(name:'EUR').format(_computed)`.

## Steps

1. Import intl NumberFormat.
2. Replace toStringAsFixed with NumberFormat.simpleCurrency(name: 'EUR').format(_computed).
3. Run analyze/tests.

## Check it

`flutter analyze` clean. `grep -c "NumberFormat" lib/features/preferences/hourly_rate_flow/calculator_form_step.dart` → 1.

## Don't touch

- Other files.

## STOP if

- Code moved.

## When you're done

Tell developer: computed rate now formatted for locale.
