import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worktrack/main.dart'
    show applyPreferredOrientationPolicy, preferredOrientationsFor;

/// Orientation policy (#49): phones stay locked to portrait, while wide screens
/// must follow the physical device instead of being forced into landscape.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('preferredOrientationsFor', () {
    test('locks a narrow (phone) screen to portrait', () {
      expect(preferredOrientationsFor(320), const <DeviceOrientation>[
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
      expect(preferredOrientationsFor(599), const <DeviceOrientation>[
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    });

    test('returns null (no lock) from the 600 breakpoint up', () {
      // `null` means "do not call setPreferredOrientations", so both portrait
      // and landscape stay allowed and the sensor drives the UI.
      expect(preferredOrientationsFor(600), isNull);
      expect(preferredOrientationsFor(1024), isNull);
    });
  });

  group('applyPreferredOrientationPolicy', () {
    final binding = TestDefaultBinaryMessengerBinding.instance;
    late List<MethodCall> platformCalls;

    setUp(() {
      platformCalls = <MethodCall>[];
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemChrome.setPreferredOrientations') {
            platformCalls.add(call);
          }
          return null;
        },
      );
    });

    tearDown(() {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });

    test('applies the portrait lock on a phone', () async {
      await applyPreferredOrientationPolicy(320);

      expect(platformCalls, hasLength(1));
      expect(platformCalls.single.arguments, <String>[
        'DeviceOrientation.portraitUp',
        'DeviceOrientation.portraitDown',
      ]);
    });

    test('never asks the platform for landscape on a wide screen', () async {
      // Regression guard for #49: the old code called this with
      // landscapeLeft/landscapeRight for `shortestSide >= 600`, forcing tablets
      // into landscape at launch.
      await applyPreferredOrientationPolicy(1024);

      expect(platformCalls, isEmpty);
    });
  });
}
