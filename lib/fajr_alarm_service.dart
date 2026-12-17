import 'dart:convert';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'azan_scheduler_service.dart';
import 'prayer_times_service.dart';

class FajrAlarm {
  const FajrAlarm({
    required this.id,
    required this.minutesBefore,
    required this.toneId,
    this.customTonePath,
    this.enabled = true,
  });

  final String id;
  final int minutesBefore;
  final String toneId;
  final String? customTonePath;
  final bool enabled;

  String get toneLabel => switch (toneId) {
    'adhan' => 'أذان هادئ',
    'salawat' => 'نغمة روحانية',
    'system' => 'نغمة الجهاز',
    _ => 'صوت من جهازك',
  };

  FajrAlarm copyWith({
    int? minutesBefore,
    String? toneId,
    String? customTonePath,
    bool? enabled,
  }) => FajrAlarm(
    id: id,
    minutesBefore: minutesBefore ?? this.minutesBefore,
    toneId: toneId ?? this.toneId,
    customTonePath: customTonePath ?? this.customTonePath,
    enabled: enabled ?? this.enabled,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'minutesBefore': minutesBefore,
    'toneId': toneId,
    'customTonePath': customTonePath,
    'enabled': enabled,
  };

  factory FajrAlarm.fromJson(Map<String, dynamic> json) => FajrAlarm(
    id: json['id'] as String,
    minutesBefore: json['minutesBefore'] as int,
    toneId: json['toneId'] as String? ?? 'adhan',
    customTonePath: json['customTonePath'] as String?,
    enabled: json['enabled'] as bool? ?? true,
  );
}

/// Schedules each enabled alarm for the upcoming week. Fajr changes every day,
/// so a fixed repeating notification would drift from the actual prayer time.
class FajrAlarmService {
  FajrAlarmService._();

  static const _storageKey = 'fajr_alarms_v1';
  static const _channelPrefix = 'fajr_alarm_';
  static const _firstNotificationId = 61000;
  static const maxAlarms = 7;
  static const _scheduledDays = 7;
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<List<FajrAlarm>> loadAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_storageKey);
    if (value == null || value.isEmpty) return const [];
    try {
      final decoded = jsonDecode(value) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(FajrAlarm.fromJson)
          .take(maxAlarms)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveAlarms(List<FajrAlarm> alarms) async {
    final safe = alarms.take(maxAlarms).toList(growable: false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(safe.map((alarm) => alarm.toJson()).toList()),
    );
    await scheduleAlarms(alarms: safe);
  }

  static Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await AzanSchedulerService.initialize();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
      windows: WindowsInitializationSettings(
        appName: 'مؤمن',
        appUserModelId: 'com.samirkahlawy.moamenpro',
        guid: 'b7260725-946e-44ab-a315-d1a1012c6cec',
      ),
    );
    await _notifications.initialize(settings: settings);
    _initialized = true;
  }

  static Future<void> scheduleAlarms({List<FajrAlarm>? alarms}) async {
    await _ensureInitialized();
    await _cancelScheduledAlarms();

    final location = await PrayerTimesService.loadStoredLocation();
    if (location == null) return;
    final saved = alarms ?? await loadAlarms();
    if (saved.isEmpty) return;

    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null &&
        !(await android.canScheduleExactNotifications() ?? false)) {
      return;
    }

    final now = DateTime.now();
    for (var day = 0; day < _scheduledDays; day++) {
      final date = now.add(Duration(days: day));
      final fajr = PrayerTimesService.buildForLocation(
        location,
        now: date,
      ).itemFor(PrayerTimeType.fajr).time;

      for (var index = 0; index < saved.length; index++) {
        final alarm = saved[index];
        if (!alarm.enabled) continue;
        final fireAt = fajr.subtract(Duration(minutes: alarm.minutesBefore));
        if (!fireAt.isAfter(now)) continue;

        final details = await _notificationDetails(alarm);
        await _notifications.zonedSchedule(
          id: _firstNotificationId + (index * _scheduledDays) + day,
          title: 'منبّه الفجر',
          body: 'باقي ${alarm.minutesBefore} دقيقة على أذان الفجر',
          scheduledDate: tz.TZDateTime.from(fireAt, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          payload: 'fajr_alarm',
        );
      }
    }
  }

  static Future<NotificationDetails> _notificationDetails(
    FajrAlarm alarm,
  ) async {
    final sound = _androidSound(alarm);
    final toneKey = alarm.toneId == 'custom'
        ? (alarm.customTonePath?.hashCode ?? 0).abs().toString()
        : alarm.toneId;
    final channelId = '$_channelPrefix${alarm.id}_$toneKey';
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        channelId,
        'منبّه الفجر',
        description: 'تنبيهات يومية قبل أذان الفجر',
        importance: Importance.max,
        sound: sound,
        playSound: true,
        enableVibration: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
    );

    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        'منبّه الفجر',
        channelDescription: 'تنبيهات يومية قبل أذان الفجر',
        importance: Importance.max,
        priority: Priority.max,
        sound: sound,
        playSound: true,
        enableVibration: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
        sound: alarm.toneId == 'salawat' ? 'salawat.mp3' : 'd.mp3',
      ),
    );
  }

  static AndroidNotificationSound? _androidSound(FajrAlarm alarm) {
    return switch (alarm.toneId) {
      'adhan' => const RawResourceAndroidNotificationSound('d'),
      'salawat' => const RawResourceAndroidNotificationSound('salawat'),
      'custom' when alarm.customTonePath != null => UriAndroidNotificationSound(
        Uri.file(alarm.customTonePath!).toString(),
      ),
      _ => null,
    };
  }

  static Future<void> _cancelScheduledAlarms() async {
    for (var index = 0; index < maxAlarms; index++) {
      for (var day = 0; day < _scheduledDays; day++) {
        await _notifications.cancel(
          id: _firstNotificationId + (index * _scheduledDays) + day,
        );
      }
    }
  }

  /// Copies picked audio into app storage so the alarm retains access to it.
  static Future<String?> persistCustomTone(String sourcePath) async {
    final source = File(sourcePath);
    if (!await source.exists()) return null;
    final directory = await getApplicationDocumentsDirectory();
    final destination = File(
      '${directory.path}${Platform.pathSeparator}fajr_tone_${DateTime.now().millisecondsSinceEpoch}${_extension(sourcePath)}',
    );
    await source.copy(destination.path);
    return destination.path;
  }

  static String _extension(String path) {
    final dot = path.lastIndexOf('.');
    return dot == -1 ? '.mp3' : path.substring(dot);
  }
}
