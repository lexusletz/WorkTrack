import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../core/widgets/app_button.dart';

class UpdaterDialog extends StatelessWidget {
  const UpdaterDialog({
    required this.version,
    required this.onUpdateSelected,
    super.key,
  });

  /// The new version available
  final String version;

  /// The function called when the 'Update now' button its pressed
  final VoidCallback? onUpdateSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      // Long localized bodies or large text sizes must scroll instead of
      // clipping the dialog content.
      scrollable: true,
      title: Text(l10n.updateDialogTitle(version)),
      content: Text(l10n.updateDialogBody(version)),
      actions: [
        AppButton(
          variant: AppButtonVariant.secondary,
          onTap: () => Navigator.of(context).pop(),
          label: l10n.updateLaterLabel,
        ),
        AppButton(
          variant: AppButtonVariant.primary,
          onTap: () {
            onUpdateSelected?.call();
          },
          label: l10n.updateNowLabel,
        ),
      ],
    );
  }
}
