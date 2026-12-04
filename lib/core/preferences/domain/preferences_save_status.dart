/// Outcome of saving preferences.
///
/// The repository never returns [Ok] with [localFailed]; [localFailed] is
/// produced by the notifier from an [Error] result when the local write fails.
enum PreferencesSaveStatus { synced, remoteFailed, localFailed }
