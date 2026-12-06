import 'package:logging/logging.dart';

import '../../utils/exceptions.dart';
import '../../utils/result.dart';
import '../domain/preferences_model.dart';
import '../domain/preferences_repository_interface.dart';
import '../domain/preferences_save_status.dart';
import 'data_sources/local_preferences_data_source.dart';
import 'data_sources/remote_preferences_data_source.dart';

class PreferencesRepositoryImpl implements PreferencesRepositoryInterface {
  final RemotePreferencesDataSource? _remoteDataSource;
  final LocalPreferencesDataSource _localDataSource;

  final Logger _logger = Logger('PreferencesRepositoryImpl');

  PreferencesRepositoryImpl(this._remoteDataSource, this._localDataSource);

  // Load
  //   a. If there is no connection, it should load the local preferences.
  //   b. If there is no local preferences, it should use the default ones.
  //   c. If there is connection, it should load the preferences from the
  //      server and save them locally.
  @override
  Future<Result<Preferences>> load() async {
    if (_remoteDataSource == null || !_remoteDataSource.isEnabled) {
      return Result.ok(await _localDataSource.load());
    }
    try {
      final remotePrefs = await _remoteDataSource.load();
      try {
        await _localDataSource.save(remotePrefs);
      } catch (e, stackTrace) {
        _logger.warning('Local cache write failed (ignored): $e', e, stackTrace);
      }

      return Result.ok(remotePrefs);
    } on NetworkException catch (_) {
      final localPrefs = await _localDataSource.load();
      return Result.ok(localPrefs);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  // Local First Strategy
  //
  // NOTE: We could add that locally we save if the preferences were saved on the
  //  server correctly, if not, we could retry when the user opens the app again
  //  or when we know there is connection.
  @override
  Future<Result<PreferencesSaveStatus>> save(Preferences prefs) async {
    try {
      await _localDataSource.save(prefs);
    } catch (e, stackTrace) {
      _logger.severe('Local save failed: $e', e, stackTrace);
      return Error(e is Exception ? e : Exception(e.toString()));
    }

    if (_remoteDataSource == null || !_remoteDataSource.isEnabled) {
      return Ok(PreferencesSaveStatus.synced);
    }

    try {
      await _remoteDataSource.save(prefs);
    } on Exception catch (e) {
      _logger.warning("Remote save failed (ignored): $e");
      return Ok(PreferencesSaveStatus.remoteFailed);
    }

    return Ok(PreferencesSaveStatus.synced);
  }
}
