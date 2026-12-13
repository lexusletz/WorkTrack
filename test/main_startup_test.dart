import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worktrack/core/utils/startup_guard.dart';

/// `main()` must reach `runApp()` even when optional startup work fails (#41:
/// a failing notification init aborted the first frame and left a blank app).
void main() {
  final originalDebugPrint = debugPrint;
  final printed = <String>[];

  setUp(() {
    printed.clear();
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) printed.add(message);
    };
  });
  tearDown(() => debugPrint = originalDebugPrint);

  group('runNonFatal', () {
    test('swallows the task error', () async {
      await expectLater(
        runNonFatal('boom', () async => throw StateError('boom')),
        completes,
      );
    });

    test('swallows asynchronous errors thrown after an await', () async {
      await expectLater(
        runNonFatal('slow-boom', () async {
          await Future<void>.delayed(Duration.zero);
          throw StateError('late boom');
        }),
        completes,
      );
    });

    test('reports through onError with the error and a stack trace', () async {
      final errors = <Object>[];
      final stacks = <StackTrace>[];

      await runNonFatal(
        'reported',
        () async => throw ArgumentError('bad settings'),
        onError: (error, stackTrace) {
          errors.add(error);
          stacks.add(stackTrace);
        },
      );

      expect(errors, hasLength(1));
      expect(errors.single, isA<ArgumentError>());
      expect(stacks.single, isA<StackTrace>());
      // onError replaces the default logging.
      expect(printed, isEmpty);
    });

    test('logs the label, error and stack trace without onError', () async {
      await runNonFatal(
        'notifications',
        () async => throw StateError('no channel'),
      );

      final output = printed.join('\n');
      expect(output, contains('startup: "notifications" failed (non-fatal)'));
      expect(output, contains('no channel'));
      // A stack trace is included so the failure stays diagnosable.
      expect(output, contains('#0'));
    });

    test('does not propagate a throwing onError handler', () async {
      var handled = false;

      await expectLater(
        runNonFatal(
          'handler-boom',
          () async => throw StateError('task boom'),
          onError: (error, stackTrace) {
            handled = true;
            throw StateError('handler boom');
          },
        ),
        completes,
      );

      expect(handled, isTrue);
      // The handler failure is logged instead of escaping, so the app keeps
      // running even when the reporting path is broken.
      final output = printed.join('\n');
      expect(
        output,
        contains('startup: "handler-boom" error handler failed (non-fatal)'),
      );
      expect(output, contains('handler boom'));
    });

    test('awaits an async onError and swallows its failure', () async {
      var handlerFinished = false;

      await expectLater(
        runNonFatal(
          'async-handler-boom',
          () async => throw StateError('task boom'),
          onError: (error, stackTrace) async {
            // The await forces the handler to suspend: if `runNonFatal` does
            // not await the handler, this body has not run yet when it returns
            // and the flag below stays false.
            await Future<void>.delayed(Duration.zero);
            handlerFinished = true;
            throw StateError('async handler boom');
          },
        ),
        completes,
      );

      // Proves the handler was awaited, not just started.
      expect(handlerFinished, isTrue);
      final output = printed.join('\n');
      expect(
        output,
        contains(
          'startup: "async-handler-boom" error handler failed (non-fatal)',
        ),
      );
      expect(output, contains('async handler boom'));

      // Drain the event loop: a leaked, unawaited handler future would report
      // an uncaught error here and fail the test.
      await Future<void>.delayed(Duration.zero);
    });

    test('does not abort siblings inside Future.wait', () async {
      var fallbackRan = false;

      await expectLater(
        Future.wait([
          runNonFatal('first', () async => throw StateError('first failed')),
          runNonFatal('second', () async {
            await Future<void>.delayed(Duration.zero);
            fallbackRan = true;
          }),
          runNonFatal('third', () async => throw StateError('third failed')),
        ]),
        completes,
      );

      expect(fallbackRan, isTrue);
      expect(printed, hasLength(2));
    });
  });
}
