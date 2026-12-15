import 'dart:async';
import 'dart:convert';

import 'package:android_package_installer/android_package_installer.dart';
import 'package:flutter_file_downloader/flutter_file_downloader.dart';
import 'package:logging/logging.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:http/http.dart' as http;

import 'updater_model.dart';

class UpdaterRepository {
  final Logger logger = Logger('UpdaterRepository');

  final PackageInfo _packageInfo;

  /// Client used for the version check. Production uses the top-level
  /// `http.get`; tests inject a client that hangs or answers slowly.
  final http.Client? _client;

  /// Upper bound for the version check so an unreachable GitHub cannot delay
  /// startup or the changelog indefinitely.
  final Duration requestTimeout;

  UpdaterRepository(
    this._packageInfo, {
    http.Client? client,
    this.requestTimeout = const Duration(seconds: 10),
  }) : // The public named `client` parameter is preserved while `_client` stays private.
       _client = client; // ignore: prefer_initializing_formals

  Future<Updater> checkForUpdates() async {
    logger.info("Checking for updates...");
    final currentVersion = _getLocalVersion();

    try {
      final url = Uri.parse(
        "https://raw.githubusercontent.com/lexusletz/WorkTrack/refs/heads/main/version.json",
      );

      final response = await (_client?.get(url) ?? http.get(url)).timeout(
        requestTimeout,
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        logger.severe(
          "Error checking for updates: HTTP ${response.statusCode}: ${response.body}",
        );
        return _noUpdate();
      }
      final decodedResponse = jsonDecode(response.body) as Map<String, dynamic>;

      final downloadUrl = decodedResponse['download_url'] as String;
      final newVersionString = decodedResponse['version'] as String;

      final isNewer = VersionInfo.fromString(newVersionString)
          .isNewerThan(currentVersion);

      logger.info("Is there a new version available?: $isNewer");
      logger.info("Current app version: v${_packageInfo.version}");
      logger.info("Latest version available on github: $newVersionString");

      return Updater(
        isNewerVersionAvailable: isNewer,
        currentVersion: _packageInfo.version,
        newVersion: newVersionString,
        downloadUrl: isNewer ? downloadUrl : null,
      );
    } on TimeoutException {
      logger.severe(
        "Error checking for updates: timed out after "
        "${requestTimeout.inSeconds}s",
      );
      return _noUpdate();
    } catch (e) {
      logger.severe("Error checking for updates: $e");
      return _noUpdate();
    }
  }

  /// A check that could not determine a newer version, so the app keeps
  /// running and the changelog is not blocked.
  Updater _noUpdate() => Updater(
    isNewerVersionAvailable: false,
    currentVersion: _packageInfo.version,
    newVersion: "",
    downloadUrl: null,
  );

  Future<void> downloadNewVersion({required String downloadUrl}) async {
    logger.info("Downloading new version from $downloadUrl");
    FileDownloader.downloadFile(
      url: downloadUrl,
      name: "WorkTrack.apk",
      onProgress: (String? filename, double progress) {
        logger.info("Filename: $filename, download progress: $progress");
      },
      onDownloadCompleted: (String? path) async {
        if (path != null) {
          logger.info("Download completed at: $path");
          await AndroidPackageInstaller.installApk(apkFilePath: path);
        }
      },
      onDownloadError: (String error) {
        logger.severe("Download error: $error");
      },
      notificationType: NotificationType.progressOnly,
    );
  }

  VersionInfo _getLocalVersion() {
    return VersionInfo.fromString(_packageInfo.version);
  }
}

class VersionInfo {
  final int major;
  final int minor;
  final int patch;

  static final Logger _logger = Logger('UpdaterRepository');

  VersionInfo(this.major, this.minor, this.patch);

  bool isNewerThan(VersionInfo other) {
    if (major != other.major) return major > other.major;
    if (minor != other.minor) return minor > other.minor;
    return patch > other.patch;
  }

  @override
  bool operator ==(Object other) =>
      other is VersionInfo &&
      other.major == major &&
      other.minor == minor &&
      other.patch == patch;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  factory VersionInfo.fromString(String version) {
    try {
      // Strip leading 'v' or 'V'.
      var v = version.trim();
      if (v.startsWith('v') || v.startsWith('V')) {
        v = v.substring(1);
      }

      // Handle empty string.
      if (v.isEmpty) {
        return VersionInfo(0, 0, 0);
      }

      // Split off build metadata and pre-release.
      v = v.split('+').first.split('-').first;

      if (v.isEmpty) {
        return VersionInfo(0, 0, 0);
      }

      final parts = v.split('.');
      int parsePart(int i) {
        if (i >= parts.length) return 0;
        final p = parts[i].trim();
        if (p.isEmpty) return 0;
        return int.parse(p);
      }

      return VersionInfo(parsePart(0), parsePart(1), parsePart(2));
    } catch (e, st) {
      _logger.warning('Failed to parse version "$version": $e', e, st);
      return VersionInfo(0, 0, 0);
    }
  }
}
