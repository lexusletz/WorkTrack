import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/app_localizations.dart';
import '../preferences/providers/preferences_providers.dart';
import '../widgets/app_button.dart';
import '../updater/updater_providers.dart';
import 'changelog.dart';

const String lastSeenVersionKey = 'last_seen_version';

class ChangelogHost extends ConsumerStatefulWidget {
  const ChangelogHost({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<ChangelogHost> createState() => _ChangelogHostState();
}

class _ChangelogHostState extends ConsumerState<ChangelogHost> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShow());
  }

  Future<void> _maybeShow() async {
    if (_shown || !mounted) return;
    _shown = true;
    final prefs = ref.read(sharedPrefsProvider);
    final packageInfo = ref.read(packageInfoProvider);
    final locale = Localizations.localeOf(context);
    final language = locale.languageCode == 'es'
        ? ChangelogLanguage.es
        : ChangelogLanguage.en;
    final lastSeen = prefs.getString(lastSeenVersionKey);
    final changes = unseenChanges(
      lastSeen: lastSeen,
      current: packageInfo.version,
      language: language,
    );
    // First install: persist the current version as the baseline and stay
    // silent, so a brand-new install is not greeted with every release's
    // notes. This also covers the migration path from <= 1.0.17: installing
    // 1.1.0 requires uninstalling the debug-key build, which wipes
    // SharedPreferences, so those users never reach this branch with an old
    // `lastSeen`. They will not see this in-app changelog (intentional); these
    // users only get the signing warning from docs/release-notes/v1.1.0.md.
    // The in-app updater cannot deliver it: the old build has the old dialog.
    if (lastSeen == null) {
      ref.read(changelogServiceProvider).markSeen(packageInfo.version);
      return;
    }
    if (changes.isEmpty) return;

    // The updater has priority: await the shared check (no duplicate request)
    // and skip the changelog when an update is pending, so both hosts never
    // stack two AlertDialogs.
    await ref.read(updaterProvider.notifier).ensureChecked();
    if (!mounted || ref.read(updaterProvider).hasNewVersion) return;

    final l10n = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        // The 1.1.0 list has eight entries; keep it scrollable so large text
        // sizes or short screens never overflow.
        scrollable: true,
        title: Text(l10n.changelogTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: changes.map((c) => Text('• $c')).toList(),
        ),
        actions: [
          AppButton(
            variant: AppButtonVariant.secondary,
            onTap: () => Navigator.of(ctx).pop(),
            label: l10n.changelogDismiss,
          ),
        ],
      ),
    );
    if (!mounted) return;
    ref.read(changelogServiceProvider).markSeen(packageInfo.version);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

final changelogServiceProvider = Provider<ChangelogService>((ref) {
  return ChangelogService(ref.watch(sharedPrefsProvider));
});

class ChangelogService {
  ChangelogService(this._prefs);
  final SharedPreferences _prefs;

  void markSeen(String version) {
    _prefs.setString(lastSeenVersionKey, version);
  }
}
