import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FajrAlarm {
  const FajrAlarm({
    required this.id,
    required this.minutesBefore,
    required this.toneId,
    this.prayerType = 'fajr',
    this.customTonePath,
    this.enabled = true,
  });

  final String id;
  final int minutesBefore;
  final String toneId;
  final String prayerType;
  final String? customTonePath;
  final bool enabled;

  int get hoursBefore => minutesBefore ~/ 60;
  int get remainingMinutes => minutesBefore % 60;
  String get prayerLabel => switch (prayerType) {
    'dhuhr' => 'الظهر',
    'asr' => 'العصر',
    'maghrib' => 'المغرب',
    'isha' => 'العشاء',
    _ => 'الفجر',
  };
  String get toneLabel => switch (toneId) {
    'system' => 'نغمة المنبّه في الهاتف',
    'dawn' => 'إشراقة الصباح',
    'bells' => 'أجراس هادئة',
    'pulse' => 'نبضة منبّه متدرجة',
    'custom' => 'صوت من الهاتف',
    _ => 'نغمة المنبّه في الهاتف',
  };
  String get offsetLabel {
    if (minutesBefore == 0) return 'عند دخول وقت $prayerLabel';
    final parts = <String>[];
    if (hoursBefore > 0) parts.add('$hoursBefore س');
    if (remainingMinutes > 0) parts.add('$remainingMinutes د');
    return 'قبل $prayerLabel بـ ${parts.join(' و ')}';
  }

  FajrAlarm copyWith({
    int? minutesBefore,
    String? toneId,
    String? prayerType,
    String? customTonePath,
    bool? enabled,
  }) => FajrAlarm(
    id: id,
    minutesBefore: minutesBefore ?? this.minutesBefore,
    toneId: toneId ?? this.toneId,
    prayerType: prayerType ?? this.prayerType,
    customTonePath: customTonePath ?? this.customTonePath,
    enabled: enabled ?? this.enabled,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'minutesBefore': minutesBefore.clamp(0, 720),
    'toneId': toneId,
    'prayerType': prayerType,
    'customTonePath': customTonePath,
    'enabled': enabled,
  };

  factory FajrAlarm.fromJson(Map<String, dynamic> json) => FajrAlarm(
    id: json['id'] as String,
    minutesBefore: (json['minutesBefore'] as num? ?? 20).toInt().clamp(0, 720).toInt(),
    toneId: switch (json['toneId'] as String? ?? 'system') {
      'adhan' || 'salawat' => 'system',
      final tone => tone,
    },
    prayerType: json['prayerType'] as String? ?? 'fajr',
    customTonePath: json['customTonePath'] as String?,
    enabled: json['enabled'] as bool? ?? true,
  );
}

/// Native exact alarms play through Android's alarm stream, not a notification
/// channel, so they can be relied on while the app is closed.
class FajrAlarmService {
  FajrAlarmService._();

  static const _storageKey = 'fajr_alarms_v1';
  static const maxAlarms = 7;
  static const _channel = MethodChannel(
    'com.samirkahlawy.moamenpro/fajr_alarm',
  );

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

  static Future<bool> saveAlarms(List<FajrAlarm> alarms) async {
    final safe = alarms.take(maxAlarms).toList(growable: false);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(safe.map((alarm) => alarm.toJson()).toList()),
    );
    return scheduleAlarms();
  }

  static Future<bool> scheduleAlarms({List<FajrAlarm>? alarms}) async {
    if (alarms != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(alarms.map((alarm) => alarm.toJson()).toList()),
      );
    }
    try {
      return await _channel.invokeMethod<bool>('sync') ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// معاينة نغمة: بتشتغل بنفس صوت المنبّه (USAGE_ALARM) من غير ما تجدول حاجة.
  /// بترجع false لو المنصة رفضت، عشان الشاشة ما تدّعيش إن فيه صوت شغال.
  static Future<bool> previewTone({
    required String toneId,
    String? customTonePath,
  }) async {
    try {
      final started = await _channel.invokeMethod<bool>('previewTone', {
        'toneId': toneId,
        'path': customTonePath,
      });
      return started ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> stopTonePreview() async {
    try {
      await _channel.invokeMethod<bool>('stopTonePreview');
    } on PlatformException {
      // مفيش معاينة شغالة أصلاً.
    } on MissingPluginException {
      // منصة مش مدعومة.
    }
  }

  static Future<String?> persistCustomTone(String sourcePath) async {
    final source = File(sourcePath);
    if (!await source.exists() || await source.length() == 0) return null;
    final support = await getApplicationSupportDirectory();
    final tones = Directory(
      '${support.path}${Platform.pathSeparator}alarm_tones',
    );
    if (!await tones.exists()) await tones.create(recursive: true);
    final dot = sourcePath.lastIndexOf('.');
    final extension = dot == -1 ? '.mp3' : sourcePath.substring(dot);
    final destination = File(
      '${tones.path}${Platform.pathSeparator}alarm_${DateTime.now().millisecondsSinceEpoch}$extension',
    );
    await source.copy(destination.path);
    return destination.path;
  }
}

