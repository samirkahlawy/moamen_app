import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages the optional, persistent Android notification for the next salah.
class PrayerCountdownNotificationService {
  const PrayerCountdownNotificationService._();

  static const String _enabledKey =
      'settings_prayer_countdown_notification_enabled';
  static const MethodChannel _channel = MethodChannel(
    'com.samirkahlawy.moamenpro/prayer_countdown',
  );

  static bool get isSupportedPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledKey) ?? false;
  }

  static Future<bool> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();

    if (!enabled) {
      await prefs.setBool(_enabledKey, false);
      if (!isSupportedPlatform) return true;
      try {
        await _channel.invokeMethod<void>('cancel');
      } on PlatformException {
        // The preference remains off even if Android cannot be reached.
      } on MissingPluginException {
        // The preference remains off even if the native side is unavailable.
      }
      return true;
    }

    if (!isSupportedPlatform) return false;

    final notifications = FlutterLocalNotificationsPlugin();
    final android = notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final permissionGranted = await android?.requestNotificationsPermission();
    if (permissionGranted == false) return false;

    await prefs.setBool(_enabledKey, true);
    try {
      final synced = await _channel.invokeMethod<bool>('sync');
      if (synced == true) return true;
    } on PlatformException {
      // Roll back below.
    } on MissingPluginException {
      // Roll back below.
    }

    await prefs.setBool(_enabledKey, false);
    try {
      await _channel.invokeMethod<void>('cancel');
    } on PlatformException {
      // Best-effort cleanup.
    } on MissingPluginException {
      // Best-effort cleanup.
    }
    return false;
  }

  /// Restores the notification after app launch or when prayer location changes.
  static Future<void> rescheduleIfEnabled() async {
    if (!isSupportedPlatform || !await isEnabled()) return;
    try {
      await _channel.invokeMethod<bool>('sync');
    } on PlatformException {
      // Best effort; the boot receiver also restores it after reboot.
    } on MissingPluginException {
      // Best effort; the native implementation may be absent on old builds.
    }
  }
}
