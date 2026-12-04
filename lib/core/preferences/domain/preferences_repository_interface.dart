import '../../utils/result.dart';
import 'preferences_model.dart';
import 'preferences_save_status.dart';

abstract class PreferencesRepositoryInterface {
  Future<Result<PreferencesSaveStatus>> save(Preferences prefs);
  Future<Result<Preferences>> load();
}
