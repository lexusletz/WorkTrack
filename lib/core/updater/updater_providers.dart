import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'updater_model.dart';
import 'updater_repository.dart';

final packageInfoProvider = Provider<PackageInfo>((ref) {
  throw UnimplementedError();
});

final updaterRepositoryProvider = Provider<UpdaterRepository>((ref) {
  return UpdaterRepository(ref.watch(packageInfoProvider));
});

class UpdaterNotifier extends Notifier<Updater> {
  final Logger logger = Logger('UpdaterNotifier');

  /// The check currently in flight, if any.
  ///
  /// Shared by every caller of [ensureChecked] so two widgets that start at the
  /// same time (the updater host and the changelog host) issue a single request.
  Future<void>? _inFlight;

  @override
  Updater build() {
    return const Updater(
      isNewerVersionAvailable: false,
      currentVersion: "",
      newVersion: "",
      downloadUrl: null,
    );
  }

  Future<void> checkForUpdates() async {
    final result = await ref.read(updaterRepositoryProvider).checkForUpdates();
    state = result;
  }

  /// Checks for updates, reusing the request already in progress.
  ///
  /// Callers await the shared future, then read [updaterProvider] to decide
  /// what to render. Once the check finishes the slot is cleared, so a later
  /// call checks again instead of returning stale state.
  Future<void> ensureChecked() {
    return _inFlight ??= checkForUpdates().whenComplete(() {
      _inFlight = null;
    });
  }

  Future<void> downloadAndInstallUpdate() async {
    // Only works on Android
    if (Platform.isAndroid) {
      final downloadUrl = state.downloadUrl;
      if (downloadUrl != null && downloadUrl.isNotEmpty) {
        await ref
            .read(updaterRepositoryProvider)
            .downloadNewVersion(downloadUrl: downloadUrl);
      }
    }
  }
}

final updaterProvider = NotifierProvider<UpdaterNotifier, Updater>(
  UpdaterNotifier.new,
);
