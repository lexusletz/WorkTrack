import 'package:material_ui/material_ui.dart';

import '../../core/widgets/bottom_padding.dart';
import 'widgets/accumulated_section.dart';
import 'widgets/amounts_section.dart';
import 'widgets/month_calendar.dart';
import 'widgets/dashboard_header.dart';

/// Width at (and above) which the dashboard switches to the wide 30/70 layout
/// when the device is in landscape.
///
/// Keep in sync with the breakpoint the rest of the app uses for tablets
/// (`lib/main.dart` picks orientations from the same 600 px threshold).
const double kDashboardWideBreakpoint = 600;

/// Horizontal padding applied to the dashboard content, and reused as the gap
/// between the summary column and the calendar in the wide layout.
const double kDashboardHorizontalPadding = 14.0;

/// Identifies the scrollable summary column in the wide layout, so tests can
/// measure the 30/70 split without depending on private types.
const Key kDashboardSummaryKey = Key('dashboard_summary');

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        top: true,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: BottomPadding.of(context)),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bool wide =
                  MediaQuery.orientationOf(context) == Orientation.landscape &&
                  constraints.maxWidth >= kDashboardWideBreakpoint;
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: kDashboardHorizontalPadding,
                ),
                child: wide
                    ? const _WideDashboardLayout()
                    : const _CompactDashboardLayout(),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Mobile layout: summary on top, calendar taking the remaining height.
class _CompactDashboardLayout extends StatelessWidget {
  const _CompactDashboardLayout();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardHeader(),
        AccumulatedSection(),
        SizedBox(height: 10),
        AmountsSection(),
        Expanded(child: MonthCalendar()),
      ],
    );
  }
}

/// Wide layout: 30 % summary / 70 % full-height calendar.
///
/// The summary scrolls on its own so short viewports and the 1.3 text scale
/// never produce a `RenderFlex` overflow. There is no reserved space for the
/// day editor: tapping a day opens `DayEditorPanel` as a bottom sheet (see
/// `calendar_grid.dart`).
class _WideDashboardLayout extends StatelessWidget {
  const _WideDashboardLayout();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 3,
          child: SingleChildScrollView(
            key: kDashboardSummaryKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DashboardHeader(),
                AccumulatedSection(),
                SizedBox(height: 10),
                AmountsSection(),
              ],
            ),
          ),
        ),
        SizedBox(width: kDashboardHorizontalPadding),
        Expanded(flex: 7, child: MonthCalendar()),
      ],
    );
  }
}
