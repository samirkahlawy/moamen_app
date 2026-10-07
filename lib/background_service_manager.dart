/*import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:moamen_app/prayer_times_service.dart';

class BackgroundServiceManager {
  const BackgroundServiceManager._();

  static const String notificationChannelId = 'moamen_foreground_channel';
  static const String notificationChannelName = 'خدمة مؤمن في الخلفية';
  static const int foregroundNotificationId = 999;

  /// تهيئة الخدمة وتكوينها
  static Future<void> initialize() async {
    final service = FlutterBackgroundService();

    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      notificationChannelId,
      notificationChannelName,
      description: 'تبقي التطبيق نشطاً في الخلفية لتحديث أوقات الصلاة والعد التنازلي',
      importance: Importance.low,
      playSound: false,
      enableVibration: false,
    );

    final androidImplementation = flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidImplementation != null) {
      await androidImplementation.createNotificationChannel(channel);
    }

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: true,
        isForegroundMode: true,
        notificationChannelId: notificationChannelId,
        foregroundServiceNotificationId: foregroundNotificationId,
        initialNotificationTitle: 'تطبيق مؤمن',
        initialNotificationContent: 'جاري تشغيل الخدمة في الخلفية...',
      ),
      iosConfiguration: IosConfiguration(
        autoStart: true,
        onForeground: onStart,
        onBackground: onIosBackground,
      ),
    );
  }

  @pragma('vm:entry-point')
  static Future<bool> onIosBackground(ServiceInstance service) async {
    return true;
  }

  @pragma('vm:entry-point')
  static void onStart(ServiceInstance service) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();

    final FlutterLocalNotificationsPlugin notificationsPlugin =
        FlutterLocalNotificationsPlugin();

    // تهيئة التنبيهات في الأيزوليت الخاص بالخلفية لضمان عملها بشكل صحيح
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );
    await notificationsPlugin.initialize(settings: initializationSettings);

    Timer.periodic(const Duration(seconds: 1), (timer) async {
      try {
        final location = await PrayerTimesService.loadStoredLocation();
        if (location == null) {
          await notificationsPlugin.show(
            id: foregroundNotificationId,
            title: 'تطبيق مؤمن',
            body: 'يرجى فتح التطبيق لتحديد موقعك لحساب مواقيت الصلاة',
            notificationDetails: const NotificationDetails(
              android: AndroidNotificationDetails(
                notificationChannelId,
                notificationChannelName,
                importance: Importance.low,
                ongoing: true,
                showWhen: false,
                onlyAlertOnce: true,
              ),
            ),
          );
          return;
        }

        final now = DateTime.now();
        final prayerTimes = PrayerTimesService.buildForLocation(location, now: now);
        final nextPrayer = prayerTimes.nextPrayer;
        final remaining = prayerTimes.remainingToNext;

        // تنسيق العد التنازلي: -MM:SS أو -HH:MM:SS
        final remainingText = _formatRemainingCountdown(remaining);
        
        final String title = 'التالي ${nextPrayer.nameAr}';
        final String prayerFormattedTime = PrayerTimesService.formatTime(nextPrayer.time);
        final String amPm = _getAmPm(nextPrayer.time);
        final String body = '$prayerFormattedTime $amPm  $remainingText';

        await notificationsPlugin.show(
          id: foregroundNotificationId,
          title: title,
          body: body,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              notificationChannelId,
              notificationChannelName,
              importance: Importance.low,
              ongoing: true,
              showWhen: false,
              onlyAlertOnce: true,
              actions: <AndroidNotificationAction>[
                AndroidNotificationAction('tracker', 'متعقب', showsUserInterface: true),
                AndroidNotificationAction('azkar', 'الأذكار', showsUserInterface: true),
                AndroidNotificationAction('qibla', 'القبلة', showsUserInterface: true),
              ],
            ),
          ),
        );
      } catch (_) {}
    });
  }

  static String _getAmPm(DateTime time) {
    return time.hour >= 12 ? 'م' : 'ص';
  }

  static String _formatRemainingCountdown(Duration duration) {
    if (duration.isNegative || duration == Duration.zero) return '-00:00';
    final hours = duration.inHours;
    final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '-${hours.toString().padLeft(2, '0')}:$minutes:$seconds';
    } else {
      return '-$minutes:$seconds';
    }
  }
}*/
