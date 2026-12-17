import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PrayerSilentService {
  const PrayerSilentService._();

  static const String enabledPrefKey = 'settings_azan_silent_enabled';
  static const String durationPrefKey = 'settings_azan_silent_duration_minutes';
  static const int defaultDurationMinutes = 30;
  static const int minDurationMinutes = 5;
  static const int maxDurationMinutes = 180;

  static const MethodChannel _channel = MethodChannel(
    'com.samirkahlawy.moamenpro/silent_mode',
  );

  static bool get isSupportedPlatform =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(enabledPrefKey) ?? false;
  }

  static Future<int> getDurationMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(durationPrefKey) ?? defaultDurationMinutes;
    return value.clamp(minDurationMinutes, maxDurationMinutes);
  }

  static Future<bool> hasDndPermission() async {
    if (!isSupportedPlatform) return false;
    try {
      final granted = await _channel.invokeMethod<bool>('hasDndPermission');
      return granted ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> openDndSettings() async {
    if (!isSupportedPlatform) return;
    try {
      await _channel.invokeMethod<bool>('openDndSettings');
    } on PlatformException {
      // Ignore if platform screen cannot be launched.
    } on MissingPluginException {
      // Ignore on unsupported runtimes.
    }
  }

  static Future<bool> setConfig({
    required bool enabled,
    required int durationMinutes,
  }) async {
    final safeDuration = durationMinutes.clamp(
      minDurationMinutes,
      maxDurationMinutes,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(enabledPrefKey, enabled);
    await prefs.setInt(durationPrefKey, safeDuration);

    return syncSchedule();
  }

  static Future<bool> syncSchedule() async {
    if (!isSupportedPlatform) return false;
    try {
      final active = await _channel.invokeMethod<bool>('syncSilentSchedule');
      return active ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> rescheduleIfEnabled() async {
    if (!isSupportedPlatform) return;
    if (await isEnabled()) {
      await syncSchedule();
    }
  }
}
