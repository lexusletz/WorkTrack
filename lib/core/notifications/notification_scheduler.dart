import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../utils/startup_guard.dart';
import 'installation_providers.dart';
import 'notification_repository.dart';

/// Watches the installation timestamp and schedules the reinstall reminder
/// once it becomes available. Permission is requested contextually inside
/// [NotificationRepository.scheduleReinstallReminder].
class NotificationScheduler extends ConsumerStatefulWidget {
  const NotificationScheduler({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<NotificationScheduler> createState() =>
      _NotificationSchedulerState();
}

class _NotificationSchedulerState extends ConsumerState<NotificationScheduler> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scheduleIfReady());
    ref.listenManual(installationTimestampProvider, (prev, next) {
      next.whenData((_) => _scheduleIfReady());
    });
  }

  Future<void> _scheduleIfReady() async {
    if (!mounted) return;
    final installTime = ref.read(installationTimestampProvider).value;
    if (installTime == null) return;
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return;
    final expiration = installTime.add(const Duration(days: 7));
    // This runs from an `addPostFrameCallback` (and from a provider listener),
    // neither of which has an error sink: a failing permission request, prefs
    // read or plugin call would escape as an uncaught async error. The reminder
    // is best-effort, so it is guarded instead.
    await runNonFatal(
      'reinstall_reminder',
      () => NotificationRepository.scheduleReinstallReminder(
        expirationDate: expiration,
        l10n: l10n,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
