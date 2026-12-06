import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:worktrack/core/preferences/data/data_sources/local_preferences_data_source.dart';
import 'package:worktrack/core/preferences/data/data_sources/remote_preferences_data_source.dart';
import 'package:worktrack/core/preferences/data/preferences_repository.dart';
import 'package:worktrack/core/preferences/domain/preferences_model.dart';
import 'package:worktrack/core/preferences/domain/preferences_save_status.dart';
import 'package:worktrack/core/utils/exceptions.dart';
import 'package:worktrack/core/utils/result.dart';

/// Remote data source double: no HTTP is performed.
class _FakeRemotePreferencesDataSource extends RemotePreferencesDataSource {
  _FakeRemotePreferencesDataSource() : super('http://localhost:8080/preferences');
  bool throwNetworkExceptionOnSave = false;
  Exception? saveException;
  int saveCalls = 0;
  Preferences? lastSaved;

  @override
  Future<Preferences> load() async => Preferences.defaults;

  @override
  Future<void> save(Preferences prefs) async {
    saveCalls++;
    lastSaved = prefs;

    if (throwNetworkExceptionOnSave) {
      throw NetworkException('offline');
    }

    final exception = saveException;
    if (exception != null) {
      throw exception;
    }
  }
}

/// Remote data source double returning the `saved` prefs.
class _RemoteReturningSaved extends _FakeRemotePreferencesDataSource {
  int loadCalls = 0;

  @override
  Future<Preferences> load() async {
    loadCalls++;
    return const Preferences(
      hourlyRate: 21.75,
      dailyTargetHours: 6,
      currency: '€',
      workingDays: [1, 3, 5],
    );
  }
}

/// Local data source double that fails to persist.
class _ThrowingLocalPreferencesDataSource extends LocalPreferencesDataSource {
  _ThrowingLocalPreferencesDataSource(super.prefs);

  int saveCalls = 0;

  @override
  Future<void> save(Preferences prefs) async {
    saveCalls++;
    throw Exception('disk full');
  }
}

void main() {
  // Meaningfully different from Preferences.defaults.
  const saved = Preferences(
    hourlyRate: 21.75,
    dailyTargetHours: 6,
    currency: '€',
    workingDays: [1, 3, 5],
  );

  late SharedPreferences sharedPreferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    sharedPreferences = await SharedPreferences.getInstance();
  });

  group('PreferencesRepositoryImpl.save (local-first)', () {
    test(
      'local ok + remote ok => Ok(synced) and local cache holds the prefs',
      () async {
        final local = LocalPreferencesDataSource(sharedPreferences);
        final remote = _FakeRemotePreferencesDataSource();
        final repository = PreferencesRepositoryImpl(remote, local);

        final result = await repository.save(saved);

        expect(result, isA<Ok<PreferencesSaveStatus>>());
        expect(
          (result as Ok<PreferencesSaveStatus>).value,
          PreferencesSaveStatus.synced,
        );
        expect(remote.saveCalls, 1);
        expect(remote.lastSaved, saved);

        final cached = await local.load();
        expect(cached, saved);
      },
    );

    test(
      'local ok + remote NetworkException => Ok(remoteFailed) and local cache STILL holds the prefs',
      () async {
        final local = LocalPreferencesDataSource(sharedPreferences);
        final remote = _FakeRemotePreferencesDataSource()
          ..throwNetworkExceptionOnSave = true;
        final repository = PreferencesRepositoryImpl(remote, local);

        final result = await repository.save(saved);

        expect(result, isA<Ok<PreferencesSaveStatus>>());
        expect(
          (result as Ok<PreferencesSaveStatus>).value,
          PreferencesSaveStatus.remoteFailed,
        );
        expect(remote.saveCalls, 1);

        // Regression check for issue #12: a failed sync must not lose data
        // that was already written locally.
        final cached = await local.load();
        expect(cached, saved);
      },
    );

    test(
      'local save throws => Error and remote.save is never called',
      () async {
        final local = _ThrowingLocalPreferencesDataSource(sharedPreferences);
        final remote = _FakeRemotePreferencesDataSource();
        final repository = PreferencesRepositoryImpl(remote, local);

        final result = await repository.save(saved);

        expect(result, isA<Error<PreferencesSaveStatus>>());
        expect(
          (result as Error<PreferencesSaveStatus>).error,
          isA<Exception>(),
        );
        expect(local.saveCalls, 1);
        expect(remote.saveCalls, 0);
      },
    );

    test(
      'local ok + remote non-NetworkException (FormatException) => Ok(remoteFailed) and local cache holds the prefs',
      () async {
        final local = LocalPreferencesDataSource(sharedPreferences);
        final remote = _FakeRemotePreferencesDataSource()
          ..saveException = const FormatException('invalid payload');
        final repository = PreferencesRepositoryImpl(remote, local);

        final result = await repository.save(saved);

        // The production remote data source normalises failures into
        // NetworkException, but the repository contract itself must tolerate
        // ANY Exception from the remote layer.
        expect(result, isA<Ok<PreferencesSaveStatus>>());
        expect(
          (result as Ok<PreferencesSaveStatus>).value,
          PreferencesSaveStatus.remoteFailed,
        );
        expect(remote.saveCalls, 1);

        final cached = await local.load();
        expect(cached, saved);
      },
    );
  });

  group('PreferencesRepositoryImpl.load (remote-first)', () {
    test(
      'remote success + cache write failure => Ok(remote) and remote.load called',
      () async {
        final local = _ThrowingLocalPreferencesDataSource(sharedPreferences);
        final remote = _RemoteReturningSaved();
        final repository = PreferencesRepositoryImpl(remote, local);

        final result = await repository.load();

        expect(result, isA<Ok<Preferences>>());
        expect((result as Ok<Preferences>).value, saved);
        expect(remote.loadCalls, 1);
      },
    );
  });
}
