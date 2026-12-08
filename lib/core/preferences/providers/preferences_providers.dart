import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/result.dart';
import '../data/data_sources/local_preferences_data_source.dart';
import '../data/data_sources/remote_preferences_data_source.dart';
import '../data/preferences_repository.dart';
import '../domain/preferences_model.dart';
import '../domain/preferences_repository_interface.dart';
import '../domain/preferences_save_status.dart';

final sharedPrefsProvider = Provider<SharedPreferences>((_) {
  throw UnimplementedError();
});

final localPreferencesRepositoryProvider = Provider<LocalPreferencesDataSource>(
  (ref) {
    final prefs = ref.watch(sharedPrefsProvider);

    return LocalPreferencesDataSource(prefs);
  },
);

final remotePreferencesRepositoryProvider =
    Provider<RemotePreferencesDataSource?>((ref) {
      const url = String.fromEnvironment('REMOTE_PREFERENCES_URL', defaultValue: '');
      if (url.isEmpty) return null;
      if (kReleaseMode && Uri.tryParse(url)?.scheme != 'https') return null;
      return RemotePreferencesDataSource(url);
    });

final preferencesRepositoryProvider = Provider<PreferencesRepositoryInterface>((
  ref,
) {
  final local = ref.watch(localPreferencesRepositoryProvider);
  final remote = ref.watch(remotePreferencesRepositoryProvider);

  return PreferencesRepositoryImpl(remote, local);
});

class PreferencesNotifier extends AsyncNotifier<Preferences> {
  @override
  Future<Preferences> build() async {
    final prefsResult = await ref.watch(preferencesRepositoryProvider).load();

    switch (prefsResult) {
      case Ok<Preferences>():
        return prefsResult.value;
      case Error<Preferences>():
        return Preferences.defaults;
    }
  }

  /// Saves [next] and returns whether it was persisted locally.
  ///
  /// Returns `true` when data was persisted locally ([PreferencesSaveStatus.synced]
  /// or [PreferencesSaveStatus.remoteFailed]), and `false` only when the local
  /// write failed. Callers may close the screen on a remote-sync failure because
  /// the local data is already saved.
  Future<bool> savePreferences(Preferences next) async {
    final status = ref.read(preferencesSaveStatusProvider.notifier);
    status.clear();

    final result = await ref.read(preferencesRepositoryProvider).save(next);

    switch (result) {
      case Ok<PreferencesSaveStatus>():
        status.set(result.value);
        state = AsyncData(next);
        HapticFeedback.lightImpact().catchError((_) {});
        return result.value == PreferencesSaveStatus.synced ||
            result.value == PreferencesSaveStatus.remoteFailed;

      case Error<PreferencesSaveStatus>():
        status.set(PreferencesSaveStatus.localFailed);
        return false;
    }
  }
}

final preferencesProvider =
    AsyncNotifierProvider<PreferencesNotifier, Preferences>(
      PreferencesNotifier.new,
    );

class PreferencesSaveStatusNotifier extends Notifier<PreferencesSaveStatus?> {
  @override
  PreferencesSaveStatus? build() => null;

  void set(PreferencesSaveStatus status) => state = status;

  void clear() => state = null;
}

final preferencesSaveStatusProvider =
    NotifierProvider<PreferencesSaveStatusNotifier, PreferencesSaveStatus?>(
      PreferencesSaveStatusNotifier.new,
    );
