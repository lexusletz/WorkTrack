import 'package:flutter/foundation.dart';

/// Runs [task] without letting a failure escape.
///
/// Startup work that the first frame does not depend on (notifications,
/// network font preloading, …) must never abort `main()`: an unhandled error
/// there means the user stares at a blank window. Failures are reported through
/// [onError] when given, otherwise logged with [debugPrint].
///
/// The guarantee is unconditional: a failing [onError] handler is logged and
/// swallowed too, so callers can use this as an `addPostFrameCallback` body
/// without a second layer of protection.
Future<void> runNonFatal(
  String label,
  Future<void> Function() task, {
  void Function(Object error, StackTrace stack)? onError,
}) async {
  try {
    await task();
  } catch (error, stackTrace) {
    if (onError == null) {
      debugPrint('startup: "$label" failed (non-fatal): $error\n$stackTrace');
      return;
    }

    try {
      onError(error, stackTrace);
    } catch (handlerError, handlerStack) {
      // Reporting must not become a new failure path.
      debugPrint(
        'startup: "$label" error handler failed (non-fatal): '
        '$handlerError\n$handlerStack',
      );
    }
  }
}
