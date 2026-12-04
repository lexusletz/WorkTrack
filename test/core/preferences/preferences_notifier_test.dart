import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worktrack/core/preferences/domain/preferences_model.dart';
import 'package:worktrack/core/preferences/domain/preferences_repository_interface.dart';
import 'package:worktrack/core/preferences/domain/preferences_save_status.dart';
import 'package:worktrack/core/preferences/providers/preferences_providers.dart';
import 'package:worktrack/core/utils/result.dart';

/// Hand-written fake repository. No mocking package is available.
class _FakePreferencesRepository implements PreferencesRepositoryInterface {
  Result<Preferences> loadResult = Ok(Preferences.defaults);
  Result<PreferencesSaveStatus> saveResult = const Ok(
    PreferencesSaveStatus.synced,
  );

  final List<Preferences> saveCalls = <Preferences>[];

  /// Invoked synchronously at the very start of [save], before the result is
  /// returned. Used to observe provider state while the save is in flight.
  void Function()? onSave;

  @override
  Future<Result<Preferences>> load() async => loadResult;

  @override
  Future<Result<PreferencesSaveStatus>> save(Preferences prefs) async {
    saveCalls.add(prefs);
    onSave?.call();
    return saveResult;
  }
}

void main() {
  group('PreferencesNotifier.savePreferences', () {
    test(
      'Ok(synced) updates state, sets synced status and returns true',
      () async {
        final fake = _FakePreferencesRepository()
          ..saveResult = const Ok(PreferencesSaveStatus.synced);

        final container = ProviderContainer(
          overrides: [preferencesRepositoryProvider.overrideWithValue(fake)],
        );
        addTearDown(container.dispose);

        await container.read(preferencesProvider.future);
        final next = Preferences.defaults.copyWith(hourlyRate: 12.0);

        final persisted = await container
            .read(preferencesProvider.notifier)
            .savePreferences(next);

        expect(persisted, isTrue);
        expect(
          container.read(preferencesSaveStatusProvider),
          PreferencesSaveStatus.synced,
        );
        expect(container.read(preferencesProvider).value, next);
        expect(fake.saveCalls, [next]);
      },
    );

    test(
      'Ok(remoteFailed) still updates state, sets remoteFailed status and returns TRUE',
      () async {
        final fake = _FakePreferencesRepository()
          ..saveResult = const Ok(PreferencesSaveStatus.remoteFailed);

        final container = ProviderContainer(
          overrides: [preferencesRepositoryProvider.overrideWithValue(fake)],
        );
        addTearDown(container.dispose);

        await container.read(preferencesProvider.future);
        final next = Preferences.defaults.copyWith(hourlyRate: 21.5);

        final persisted = await container
            .read(preferencesProvider.notifier)
            .savePreferences(next);

        // A remote failure must not block closing the preferences screen:
        // the data was persisted locally.
        expect(persisted, isTrue);
        expect(
          container.read(preferencesSaveStatusProvider),
          PreferencesSaveStatus.remoteFailed,
        );
        expect(container.read(preferencesProvider).value, next);
      },
    );

    test(
      'Error (local failure) sets localFailed, returns false and keeps previous state',
      () async {
        final previous = Preferences.defaults.copyWith(hourlyRate: 10.0);
        final fake = _FakePreferencesRepository()
          ..loadResult = Ok(previous)
          ..saveResult = Error<PreferencesSaveStatus>(Exception('disk full'));

        final container = ProviderContainer(
          overrides: [preferencesRepositoryProvider.overrideWithValue(fake)],
        );
        addTearDown(container.dispose);

        await container.read(preferencesProvider.future);
        expect(container.read(preferencesProvider).value, previous);

        final failedDraft = Preferences.defaults.copyWith(hourlyRate: 99.0);

        final persisted = await container
            .read(preferencesProvider.notifier)
            .savePreferences(failedDraft);

        expect(persisted, isFalse);
        expect(
          container.read(preferencesSaveStatusProvider),
          PreferencesSaveStatus.localFailed,
        );
        // The failed draft must NOT replace the last successfully loaded state.
        expect(container.read(preferencesProvider).value, previous);
        expect(container.read(preferencesProvider).value, isNot(failedDraft));
      },
    );

    test(
      'build falls back to Preferences.defaults when load returns Error',
      () async {
        final fake = _FakePreferencesRepository()
          ..loadResult = Error<Preferences>(Exception('cannot read'));

        final container = ProviderContainer(
          overrides: [preferencesRepositoryProvider.overrideWithValue(fake)],
        );
        addTearDown(container.dispose);

        final loaded = await container.read(preferencesProvider.future);

        expect(loaded, Preferences.defaults);
        expect(container.read(preferencesProvider).value, Preferences.defaults);
        expect(container.read(preferencesSaveStatusProvider), isNull);
      },
    );

    test(
      'resets the status to null before each save (two identical results still emit a status change)',
      () async {
        final fake = _FakePreferencesRepository()
          ..saveResult = const Ok(PreferencesSaveStatus.remoteFailed);

        final container = ProviderContainer(
          overrides: [preferencesRepositoryProvider.overrideWithValue(fake)],
        );
        addTearDown(container.dispose);

        await container.read(preferencesProvider.future);

        final observed = <PreferencesSaveStatus?>[];
        final sub = container.listen<PreferencesSaveStatus?>(
          preferencesSaveStatusProvider,
          (_, next) => observed.add(next),
        );
        addTearDown(sub.close);

        // First save: null -> remoteFailed.
        await container
            .read(preferencesProvider.notifier)
            .savePreferences(Preferences.defaults.copyWith(hourlyRate: 1.0));

        // The status observed from inside the repository call on the next save
        // must already be reset to null.
        PreferencesSaveStatus? statusDuringSecondSave;
        fake.onSave = () {
          statusDuringSecondSave = container.read(
            preferencesSaveStatusProvider,
          );
        };

        // Second save with the exact same outcome.
        await container
            .read(preferencesProvider.notifier)
            .savePreferences(Preferences.defaults.copyWith(hourlyRate: 2.0));

        expect(statusDuringSecondSave, isNull);
        expect(fake.saveCalls, hasLength(2));
        expect(
          observed,
          [
            PreferencesSaveStatus.remoteFailed,
            null,
            PreferencesSaveStatus.remoteFailed,
          ],
          reason: 'clear() must run before every save so listeners fire again',
        );
        expect(
          container.read(preferencesSaveStatusProvider),
          PreferencesSaveStatus.remoteFailed,
        );
      },
    );
  });
}
