import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notification_repository.dart';

final installationTimestampProvider = FutureProvider<DateTime?>((ref) async {
  if (!Platform.isIOS) return null;

  try {
    const platform = MethodChannel(
      "io.github.lexusletz.worktrack/installation",
    );

    final timestamp =
        await platform.invokeMethod<int>("getBinaryCreationDate") ?? -1;

    final installTime = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
    final expirationTime = installTime.add(const Duration(days: 7));

    // Pre-writing the timestamp here makes
    // `NotificationRepository.scheduleReinstallReminder` return on its guard
    // before scheduling anything, so the reminder never fires on iOS today.
    // Moving the key to a single owner is tracked in `TODOS.md`.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      NotificationRepository.expirationTimestampKey,
      expirationTime.millisecondsSinceEpoch,
    );

    return installTime;
  } catch (e) {
    return null;
  }
});
