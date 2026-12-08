import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferences/providers/preferences_providers.dart';
import '../../core/widgets/bottom_padding.dart';
import '../../core/ui/scaffold/dismiss_keyboard_on_interaction.dart';
import '../../core/widgets/app_button.dart';
import '../../l10n/app_localizations.dart';
import 'widgets/preferences_form.dart';
import 'widgets/preferences_header.dart';

class PreferencesScreen extends ConsumerStatefulWidget {
  const PreferencesScreen({super.key});

  @override
  ConsumerState<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends ConsumerState<PreferencesScreen> {
  final _scrollController = ScrollController();
  double _headerOpacity = 1.0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final opacity = (1 - (_scrollController.offset / 40)).clamp(0.0, 1.0);
    if (opacity != _headerOpacity) {
      setState(() => _headerOpacity = opacity);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefsAsync = ref.watch(preferencesProvider);
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        top: true,
        bottom: false,
        child: Padding(
          padding: EdgeInsets.only(bottom: BottomPadding.of(context)),
          child: DismissKeyboardOnInteraction(
            child: Container(
              margin: const EdgeInsets.only(top: 14),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Opacity(
                      opacity: _headerOpacity,
                      child: Column(
                        children: [PreferencesHeader(), SizedBox(height: 18)],
                      ),
                    ),
                  ),
                  Expanded(
                    child: PrimaryScrollController(
                      controller: _scrollController,
                      child: Builder(
                        builder: (context) {
                          if (prefsAsync.hasValue) {
                            return PreferencesForm(
                              initialPreferences: prefsAsync.value!,
                              scrollController: _scrollController,
                            );
                          }

                          if (prefsAsync.hasError) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      l10n.preferencesLoadFailed,
                                      style: TextStyle(
                                        color: colorScheme.onSurface,
                                        fontSize: 16,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    SizedBox(height: 12),
                                    AppButton(
                                      variant: AppButtonVariant.secondary,
                                      onTap: () {
                                        ref.invalidate(preferencesProvider);
                                      },
                                      label: l10n.settingsRetryLabel,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }

                          return Center(
                            child: CircularProgressIndicator(
                              key: Key('preferencesLoadingIndicator'),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}