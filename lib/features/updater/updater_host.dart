import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/updater/updater_model.dart';
import '../../core/updater/updater_providers.dart';
import 'updater_dialog.dart';

class UpdaterHost extends ConsumerStatefulWidget {
  const UpdaterHost({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<UpdaterHost> createState() => _UpdaterHostState();
}

class _UpdaterHostState extends ConsumerState<UpdaterHost>
    with WidgetsBindingObserver {
  // Tracks whether the update dialog is currently shown or has been dismissed
  // for the version currently in state. Reset to false only when hasNewVersion
  // becomes false, so a genuinely newer version later re-prompts while the
  // same version never stacks duplicate dialogs.
  bool _dialogShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _check();
    });
  }

  Future<void> _check() async {
    await ref.read(updaterProvider.notifier).checkForUpdates();
    if (!mounted) return;
    final updater = ref.read(updaterProvider);
    // Guard against malformed payloads (empty version string).
    if (updater.hasNewVersion &&
        updater.newVersion.isNotEmpty &&
        !_dialogShown) {
      _dialogShown = true;
      await showDialog<void>(
        context: context,
        builder: (context) => UpdaterDialog(
          version: updater.newVersion,
          onUpdateSelected: () {
            Navigator.of(context).pop();
            ref.read(updaterProvider.notifier).downloadAndInstallUpdate();
          },
        ),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _check();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<Updater>(updaterProvider, (prev, next) {
      if (!next.hasNewVersion) {
        _dialogShown = false;
      }
    });
    return widget.child;
  }
}