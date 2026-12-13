import 'dart:async';

import 'package:flutter/foundation.dart';

/// Runs [task] without letting a failure escape.
///
/// Startup work that must not abort `main()` (notifications, network font
/// preloading, …) is wrapped here: an unhandled error there means the user
/// stares at a blank window. Failures are reported through [onError] when
/// given, otherwise logged with [debugPrint].
///
/// The guarantee is unconditional: a failing [onError] handler is logged and
/// swallowed too. [onError] may be synchronous or asynchronous, and an async
/// handler is awaited before this function returns, so callers can use this as
/// an `addPostFrameCallback` body without a second layer of protection.
Future<void> runNonFatal(
  String label,
  Future<void> Function() task, {
  FutureOr<void> Function(Object error, StackTrace stack)? onError,
}) async {
  try {
    await task();
  } catch (error, stackTrace) {
    if (onError == null) {
      debugPrint('startup: "$label" failed (non-fatal): $error\n$stackTrace');
      return;
    }

    try {
      await onError(error, stackTrace);
    } catch (handlerError, handlerStack) {
      // Reporting must not become a new failure path.
      debugPrint(
        'startup: "$label" error handler failed (non-fatal): '
        '$handlerError\n$handlerStack',
      );
    }
  }
}
