import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    // First install: persist current version as baseline before returning.
    if (lastSeen == null) {
      ref.read(changelogServiceProvider).markSeen(packageInfo.version);
      return;
    }
    if (changes.isEmpty) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("What's new"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: changes.map((c) => Text('• $c')).toList(),
        ),
        actions: [
          AppButton(
            variant: AppButtonVariant.secondary,
            onTap: () => Navigator.of(ctx).pop(),
            label: 'OK',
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