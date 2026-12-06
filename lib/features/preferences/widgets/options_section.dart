import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/preferences/domain/preferences_save_status.dart';
import '../../../core/preferences/providers/preferences_providers.dart';
import '../../../l10n/app_localizations.dart';

class OptionsSection extends ConsumerWidget {
  const OptionsSection({
    super.key,
    required this.onSave,
    this.isActive = false,
  });

  final VoidCallback onSave;
  final bool isActive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
          ),
          padding: const EdgeInsets.only(left: 18, right: 18, top: 12),
          child: GestureDetector(
            onTap: isActive ? onSave : () {},
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 48,
              decoration: BoxDecoration(
                color: isActive
                    ? colorScheme.primary
                    : colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Text(
                  l10n.settingsSaveLabel,
                  style: TextStyle(
                    color: isActive
                        ? colorScheme.surface
                        : colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ),

        // TODO: I would like to add an animation when this section appears,
        //  so it doesn't just appear
        //
        // This reflects the last save attempt and is app-session scoped: it is
        // only visible if the user returns to the Preferences screen after a
        // failed sync, and it is not persisted across app restarts.
        ref.watch(preferencesSaveStatusProvider) ==
                PreferencesSaveStatus.remoteFailed
            ? Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.cloudOff,
                      color: colorScheme.onSurfaceVariant,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.preferencesNotSynced,
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              )
            : const SizedBox.shrink(),
      ],
    );
  }
}
