# WorkTrack Design Guidelines

Self-contained reference for UI/UX conventions. Source of truth is `lib/`; this doc summarizes observed patterns.

## Theme & color tokens

Single dark theme (`AppTheme`, `lib/core/theme/app_theme.dart`).

| Token | Hex | Use |
|---|---|---|
| surface | `#0e1411` | App background |
| surfaceContainerLowest | `#16201b` | Cards/panels lower elevation |
| surfaceContainerHighest | `#1f2c26` | Elevated containers, primaryContainer |
| outline | `#ffffff0f` (white 6%) | Borders/dividers |
| onSurface | `#5c6b62` | Secondary text |
| onSurfaceVariant | `#5c6b62` | Same |
| primary | `#7bd389` | Accent, CTAs, selection |
| primaryContainer | `#1f2c26` | Same tone as surfaceContainerHighest (not used for buttons) |
| error | `#ff6b5b` | Errors |
| tertiary | `#e8b86c` | Warning/secondary accent |

Text selection: cursor/selection handle `#7bd389`, selection bg `#7bd3894d`.

No light theme. Splash/highlight/hover/focus all transparent (`NoSplash`).

## Typography

- Font family: Google Fonts **Geologica** (`GoogleFonts.geologicaTextTheme()`). Weights 400/500/600/700 preloaded.
- Base `ThemeData.textTheme` from Geologica.
- Text scale clamped 1.0–1.3 in `MaterialApp.builder` (`MediaQuery.textScalerOf(context).clamp(1.0, 1.3)`).

## Spacing & layout

Common paddings (no central token; use these values):
- Screen horizontal: `14` (dashboard), `18` (preferences).
- Section padding: `24` all (forms/steps), `16/18` (hourly rate section).
- Card/panel: `20`–`24`.
- Day cell: `6` padding, `3` margin.
- Bottom padding via `BottomPadding.of(context)`.
- Dividers: vertical margin `10`.

Orientation: portrait on phones (shortest side < 600), landscape on tablets.

## Components

### Buttons
- Material 3. No splash. Primary buttons use `primary` (`cs.primary`) bg. Text buttons inherit primary.
- Tap targets: ensure min 48.
- Primary action button pattern (e.g. Next/Confirm): `GestureDetector` wrapping a `Container` with `height: 48`, `borderRadius: BorderRadius.circular(12)`, `color: colorScheme.primary`, and a centered `Text` with `fontWeight: FontWeight.bold`. Full-width via parent constraints. See `day_editor_panel.dart` and `explanation_step.dart`.
- Reusable `AppButton` (`lib/core/widgets/app_button.dart`): `GestureDetector` + `Container`, variants `primary` (primary bg, onPrimary text, height 48, radius 12, shadow (0,4,8,0.3)) and `secondary` (#1f2c26 bg, white 6% border, #9aa59e text). Use instead of ad-hoc button patterns.
- **Disabled state**: `AppButton(enabled: false)`. Use it when the action is temporarily unavailable (e.g. nothing to save, invalid input), not to hide the button. Behavior:
  - Background is the variant's color at 50% opacity (`withValues(alpha: 0.5)`); the label keeps its color.
  - Tap is ignored: `onTap` is not called (`GestureDetector.onTap` is `null` when `enabled` is false). Callers may still pass `onTap: null` for clarity; `OptionsSection` does this (`onTap: isActive ? onSave : null, enabled: isActive`).
  - No visual press feedback is added (no splash/highlight, as in all buttons).
  - Examples: `options_section.dart` (Save, enabled only when the draft differs from the saved preferences), `calculator_form_step.dart` (enabled when `_computed != null`), `hourly_rate_section.dart` (enabled when `_errorText == null`).
  - Accessibility: `AppButton` exposes the button role and the `enabled` state through `Semantics`, and omits the tap action while disabled. Pass `label` when `child` has no text (e.g. icon-only), since the accessible name comes from the label or the child's text.

### Inputs
- Text fields with `TextSelectionTheme` cursor `#7bd389`.
- `HourField` animated container 200ms.

### Cards / panels
- `surfaceContainerLowest`/`Highest` backgrounds, outline borders (white 6%).
- Rounded corners (Material 3 defaults).

### Bottom sheets
- `spring_bottom_sheet.dart`: transition 300ms in, 200ms out.

### Navigation
- No app bar back in main; dashboard is home. Month navigator uses PageView with 250ms `easeOut` animation.
- Preferences screen scrollable with bottom padding.

### Snackbar
- `custom_snackbar.dart`: duration 4s, 400ms `fastOutSlowIn`. Global `scaffoldMessengerKey`.

### Error view
- `friendly_error_view.dart`: 2600ms timer, AnimatedSwitcher 200ms.

## Motion

- Standard durations: 120ms (day cell), 200ms (containers/switchers), 250ms (page navigation), 300ms (sheets/flow), 800–900ms (number animations).
- Curves: `easeOut`, `easeOutCubic`, `easeInCubic`, `easeInOutCubicEmphasized`, `bounceOut` (accumulated).
- Animated number: `text_number_animation.dart` with `easeInOutCubicEmphasized`.

## Accessibility

- Text scale clamped 1.0–1.3.
- No splash; focus colors transparent (keyboard focus still via outline).
- Ensure sufficient contrast (dark bg + `#5c6b62` secondary text may be low; primary `#7bd389` on dark OK).
- Localized via ARB (en/es).

## Conventions

- Use `package:material_ui/material_ui.dart`, not `flutter/material.dart`.
- Relative imports within `lib/`.
- Global scaffold messenger key for snackbars; save status rendered by `PreferencesListener`.
- Dismiss keyboard on interaction (`DismissKeyboardOnInteraction`).

## File map

- Theme: `lib/core/theme/app_theme.dart`
- Globals: `lib/core/utils/globals.dart`
- Widgets: `lib/core/widgets/*`
- Screens: `lib/features/dashboard`, `lib/features/preferences`
