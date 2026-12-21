import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:moamen_app/prayer_times_service.dart';
import 'package:moamen_app/AzanScreen.dart';
import 'package:moamen_app/AzkarScreen.dart';
import 'package:moamen_app/QiblaScreen.dart';
import 'package:moamen_app/navigation_service.dart';
import 'package:moamen_app/azan_sound_service.dart';

class AzanSchedulerService {
  const AzanSchedulerService._();

  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // ملاحظة مهمة: أندرويد مبيدّيش تعديل إعدادات قناة موجودة (الصوت ونوع الاستخدام
  // بيتقفلوا وقت الإنشاء). عشان كده القناة الجديدة ليها id جديد — القديمة كانت
  // بتتعامل كإشعار عادي، وده اللي كان بيخلي الوضع الصامت يكتم الأذان.
  static const String _azanChannelId = 'azan_alarm_channel_v2';
  static const String _azanChannelName = 'تنبيهات الأذان (منبه)';
  static const String _azanChannelDesc = 'تشغيل صوت الأذان عند دخول وقت الصلاة';

  /// تهيئة الخدمة وإعداد المناطق الزمنية
  static Future<void> initialize() async {
    // 1. تهيئة المناطق الزمنية
    tz.initializeTimeZones();
    String timeZoneName;
    try {
      final timeZoneInfo = await FlutterTimezone.getLocalTimezone();
      timeZoneName = timeZoneInfo.identifier;
    } catch (_) {
      timeZoneName = 'Africa/Cairo'; // fallback
    }
    tz.setLocalLocation(tz.getLocation(timeZoneName));

    // 2. تهيئة التنبيهات لأندرويد و iOS
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsDarwin,
          windows: WindowsInitializationSettings(
            appName: 'مؤمن',
            appUserModelId: 'com.samirkahlawy.moamenpro',
            guid: 'b7260725-946e-44ab-a315-d1a1012c6cec',
          ),
        );

    await _notificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final actionId = response.actionId;
        if (actionId != null) {
          _handleNotificationAction(actionId);
        }
      },
    );

    // 3. إنشاء قناة الأذان المخصصة لأندرويد بصوت الأذان
    final androidImplementation = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidImplementation != null) {
      const AndroidNotificationChannel azanChannel = AndroidNotificationChannel(
        _azanChannelId,
        _azanChannelName,
        description: _azanChannelDesc,
        importance: Importance.max,
        sound: RawResourceAndroidNotificationSound('d'),
        playSound: true,
        enableVibration: true,
        // صوت الأذان على مسار المنبه، والقناة بتعدّي وضع عدم الإزعاج
        // (بصلاحية الوصول اللي التطبيق بيطلبها أصلاً لميزة الوضع الصامت).
        audioAttributesUsage: AudioAttributesUsage.alarm,
        bypassDnd: true,
      );
      await androidImplementation.createNotificationChannel(azanChannel);
    }
  }

  /// طلب صلاحيات التنبيهات والجدولة الدقيقة
  static Future<bool> requestPermissions() async {
    bool androidNotifGranted = false;
    bool androidExactAlarmGranted = true;
    bool iosGranted = false;

    // أندرويد
    final androidImplementation = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidImplementation != null) {
      androidNotifGranted =
          await androidImplementation.requestNotificationsPermission() ?? false;
      final canScheduleExactly =
          await androidImplementation.canScheduleExactNotifications() ?? false;
      if (!canScheduleExactly) {
        androidExactAlarmGranted =
            await androidImplementation.requestExactAlarmsPermission() ?? false;
      }
    }

    // iOS
    final iosImplementation = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (iosImplementation != null) {
      iosGranted =
          await iosImplementation.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }

    return (androidNotifGranted && androidExactAlarmGranted) || iosGranted;
  }

  /// جدولة مواقيت الصلاة للأيام الـ 7 القادمة بناءً على الإعدادات والموقع الجغرافي
  static Future<void> scheduleUpcomingAzans() async {
    // إلغاء تنبيهات الأذان فقط (لا نستخدم cancelAll حتى لا تُمسح
    // تذكيرات الصيام والصلاة على النبي ﷺ).
    await _cancelAzanNotificationIds();

    // A custom adhan is played by Android's exact AlarmManager receiver.
    // Do not also schedule the notification sound, otherwise both audios
    // would start together at prayer time.
    if (AzanSoundService.supportsCustomBackgroundPlayback &&
        await AzanSoundService.getCustomAzan() != null) {
      await AzanSoundService.syncNativeSchedule();
      return;
    }
    await AzanSoundService.cancelNativeSchedule();

    // تحميل الموقع الجغرافي المخزن
    final location = await PrayerTimesService.loadStoredLocation();
    if (location == null) {
      return; // لا يوجد موقع محدد بعد لحساب المواقيت
    }

    // 3. تحميل تفضيلات منبه الأذان لكل صلاة
    final prefs = await SharedPreferences.getInstance();
    final Map<PrayerTimeType, bool> alarmSettings = {};
    for (final type in PrayerTimeType.values) {
      final key = 'azan_alarm_${type.name}';
      // القيمة الافتراضية: مفعل للجميع عدا الشروق
      final defaultEnabled = type != PrayerTimeType.sunrise;
      alarmSettings[type] = prefs.getBool(key) ?? defaultEnabled;
    }

    // تنبيه الأذان لا يقبل الجدولة التقريبية: قد يطلقها Android قبل الموعد.
    // ننتظر صلاحية المنبّه الدقيق بدلاً من التضحية بوقت دخول الصلاة.
    final androidImplementation = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidImplementation != null &&
        !(await androidImplementation.canScheduleExactNotifications() ??
            false)) {
      return;
    }

    final now = DateTime.now();

    // 4. جدولة التنبيهات للأيام الـ 7 القادمة (اليوم + 6 أيام قادمة)
    for (int dayIndex = 0; dayIndex < 7; dayIndex++) {
      final date = now.add(Duration(days: dayIndex));
      final dailyTimes = PrayerTimesService.buildForLocation(
        location,
        now: date,
      );

      for (final item in dailyTimes.items) {
        // الشروق ليس صلاة مفروضة ولا يؤذن لها بالخلفية
        if (item.isSunrise) continue;

        // التحقق من تفعيل التنبيه لهذه الصلاة
        final isAlarmEnabled = alarmSettings[item.type] ?? true;
        if (!isAlarmEnabled) continue;

        // التحقق من أن وقت الصلاة لم يمر بعد
        if (item.time.isBefore(now)) continue;

        // حساب معرف فريد لكل تنبيه
        final int notificationId = (dayIndex * 10) + item.type.index;

        // تحويل وقت الصلاة إلى المنطقة الزمنية المحلية المجدولة
        final tz.TZDateTime scheduledDate = tz.TZDateTime.from(
          item.time,
          tz.local,
        );

        // إعدادات التنبيه لأندرويد
        final AndroidNotificationDetails androidDetails =
            AndroidNotificationDetails(
              _azanChannelId,
              _azanChannelName,
              channelDescription: _azanChannelDesc,
              importance: Importance.max,
              priority: Priority.max,
              sound: const RawResourceAndroidNotificationSound('d'),
              playSound: true,
              audioAttributesUsage: AudioAttributesUsage.alarm,
              category: AndroidNotificationCategory.alarm,
              fullScreenIntent: false,
              ticker: 'حان وقت صلاة ${item.nameAr}',
            );

        // إعدادات التنبيه لـ iOS
        const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
          sound: 'd.mp3',
        );

        final NotificationDetails platformDetails = NotificationDetails(
          android: androidDetails,
          iOS: iosDetails,
        );

        // جدولة التنبيه عند ثانية الصفر من وقت الصلاة فقط.
        try {
          await _notificationsPlugin.zonedSchedule(
            id: notificationId,
            title: 'حان الآن موعد صلاة ${item.nameAr}',
            body:
                'أرحنا بها يا بلال.. دخل الآن وقت صلاة ${item.nameAr} حسب توقيتك المحلي.',
            scheduledDate: scheduledDate,
            notificationDetails: platformDetails,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );
        } catch (_) {
          // لا نستخدم جدولة تقريبية للأذان؛ الدقة أولى من تنبيه مبكر.
        }
      }
    }
  }

  /// معرفات الأذان: (dayIndex * 10) + type.index لسبعة أيام.
  static Future<void> _cancelAzanNotificationIds() async {
    final ids = <int>[];
    for (int dayIndex = 0; dayIndex < 7; dayIndex++) {
      for (
        int typeIndex = 0;
        typeIndex < PrayerTimeType.values.length;
        typeIndex++
      ) {
        ids.add((dayIndex * 10) + typeIndex);
      }
    }

    const batchSize = 24;
    for (int i = 0; i < ids.length; i += batchSize) {
      final end = (i + batchSize < ids.length) ? i + batchSize : ids.length;
      await Future.wait([
        for (int j = i; j < end; j++) _notificationsPlugin.cancel(id: ids[j]),
      ]);
    }
  }

  static void _handleNotificationAction(String actionId) {
    if (actionId == 'tracker') {
      NavigationService.navigateTo(const PrayerApp());
    } else if (actionId == 'azkar') {
      NavigationService.navigateTo(const AthkarApp());
    } else if (actionId == 'qibla') {
      NavigationService.navigateTo(const QiblaScreen());
    }
  }
}

