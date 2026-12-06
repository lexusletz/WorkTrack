import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/preferences/domain/preferences_save_status.dart';
import '../../../core/preferences/providers/preferences_providers.dart';
import '../../../core/ui/custom_snackbar.dart';
import '../../../core/utils/globals.dart';
import '../../../l10n/app_localizations.dart';

class PreferencesListener extends ConsumerWidget {
  final Widget child;

  const PreferencesListener({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    ref.listen<PreferencesSaveStatus?>(preferencesSaveStatusProvider, ((
      previous,
      next,
    ) {
      final (String text, IconData icon)? message = switch (next) {
        PreferencesSaveStatus.localFailed => (
          l10n.preferencesSaveLocalFailed,
          LucideIcons.cloudOff,
        ),
        PreferencesSaveStatus.remoteFailed => (
          l10n.preferencesSaveRemoteFailed,
          LucideIcons.cloudOff,
        ),
        PreferencesSaveStatus.synced => (
          l10n.preferencesSaveSynced,
          LucideIcons.cloudCheck,
        ),
        null => null,
      };

      if (message == null) return;

      final snackbar = CustomSnackbar(text: message.$1, icon: message.$2);

      WidgetsBinding.instance.addPostFrameCallback((_) {
        scaffoldMessengerKey.currentState?.removeCurrentSnackBar();
        scaffoldMessengerKey.currentState?.showSnackBar(
          snackbar.build(colorScheme),
          snackBarAnimationStyle: snackbar.animationStyle,
        );
      });
    }));

    return child;
  }
}
