import 'package:material_ui/material_ui.dart';

import '../../core/widgets/bottom_padding.dart';
import 'widgets/accumulated_section.dart';
import 'widgets/amounts_section.dart';
import 'widgets/month_calendar.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/day_editor_panel.dart';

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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 600) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DashboardHeader(),
                            AccumulatedSection(),
                            SizedBox(height: 10),
                            AmountsSection(),
                            Expanded(child: MonthCalendar()),
                          ],
                        ),
                      ),
                      SizedBox(width: 360, child: DayEditorPanel()),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DashboardHeader(),
                    AccumulatedSection(),
                    SizedBox(height: 10),
                    AmountsSection(),
                    Expanded(child: MonthCalendar()),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}