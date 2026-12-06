import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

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
      title: Text(l10n.updateDialogTitle(version)),
      content: Text(l10n.updateDialogBody(version)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.updateLaterLabel),
        ),
        FilledButton(
          onPressed: () {
            onUpdateSelected?.call();
          },
          child: Text(l10n.updateNowLabel),
        ),
      ],
    );
  }
}
