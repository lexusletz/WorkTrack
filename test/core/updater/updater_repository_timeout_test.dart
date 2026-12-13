import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:worktrack/core/updater/updater_repository.dart';

/// Never answers, so only the repository timeout can settle the request.
class _HangingClient extends http.BaseClient {
  int requests = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    requests++;
    return Completer<http.StreamedResponse>().future;
  }
}

void main() {
  test('a timed-out check reports no update instead of throwing', () async {
    final packageInfo = PackageInfo(
      appName: 'WorkTrack',
      packageName: 'com.example.worktrack',
      version: '1.1.0',
      buildNumber: '19',
    );
    final client = _HangingClient();
    final repository = UpdaterRepository(
      packageInfo,
      client: client,
      requestTimeout: const Duration(milliseconds: 20),
    );

    final result = await repository.checkForUpdates();

    expect(client.requests, 1);
    expect(result.isNewerVersionAvailable, isFalse);
    expect(result.hasNewVersion, isFalse);
    expect(result.newVersion, isEmpty);
    expect(result.currentVersion, '1.1.0');
  });
}
