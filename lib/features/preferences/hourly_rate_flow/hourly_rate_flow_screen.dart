import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/scaffold/dismiss_keyboard_on_interaction.dart';
import '../../../l10n/app_localizations.dart';
import 'explanation_step.dart';
import 'calculator_form_step.dart';

class HourlyRateFlowScreen extends StatefulWidget {
  const HourlyRateFlowScreen({super.key});

  @override
  State<HourlyRateFlowScreen> createState() => _HourlyRateFlowScreenState();
}

class _HourlyRateFlowScreenState extends State<HourlyRateFlowScreen> {
  static const _pageDuration = Duration(milliseconds: 300);
  static const _pageCurve = Curves.easeOutCubic;

  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    return PopScope(
      // Page 1 pops the route (with no result). Page 2 steps back to page 1 instead.
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _controller.animateToPage(
            0,
            duration: _pageDuration,
            curve: _pageCurve,
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          // Title-less on purpose; the back arrow stays white on this screen,
          // whatever the theme.
          backgroundColor: cs.surface,
          scrolledUnderElevation: 0,
          foregroundColor: kAppTextWhite,
          iconTheme: const IconThemeData(color: kAppTextWhite),
        ),
        body: DismissKeyboardOnInteraction(
          child: PageView(
            controller: _controller,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: (page) => setState(() => _page = page),
            children: [
              ExplanationStep(
                onNext: () => _controller.nextPage(
                  duration: _pageDuration,
                  curve: _pageCurve,
                ),
              ),
              Semantics(
                container: true,
                // Page 2 has no visible title, so the route is named for
                // screen readers when it becomes the current step.
                namesRoute: _page == 1,
                label: _page == 1 ? l10n.hourlyRateFlowTitle : null,
                child: CalculatorFormStep(
                  isActive: _page == 1,
                  onApply: (rate) => Navigator.of(context).pop<double>(rate),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
