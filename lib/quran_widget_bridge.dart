import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// جسر ويدجت مشغّل القرآن (أندرويد فقط).
///
/// الويدجت مش بيعرف حاجة عن الصوت بنفسه: هو بيقرا حالة من التفضيلات
/// (reciter / surah / playing)، والتطبيق بيحدّثها من هنا. وأوامر أزرار
/// الويدجت (تشغيل/إيقاف، التالي، السابق) بترجع للتطبيق عن طريق نفس القناة.
///
/// ملاحظة: القناة اسمها مشترك مع [WidgetUpdateService]، لكن ده مش تعارض
/// لأن ده بيبعت أوامر لأندرويد وده بيستقبل أوامر منه.
class QuranWidgetBridge {
  QuranWidgetBridge._();

  static const MethodChannel _channel =
      MethodChannel('com.samirkahlawy.moamenpro/widget');

  static void Function(String command)? _handler;

  /// بتكتب الحالة الحالية وبتخلي الويدجت يرسم من جديد.
  static Future<void> sync({
    required String reciter,
    required String surah,
    required bool playing,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('quran_widget_reciter', reciter);
      await prefs.setString('quran_widget_surah', surah);
      await prefs.setBool('quran_widget_playing', playing);
      await _channel.invokeMethod('updatePlayerWidgets');
    } catch (_) {
      // الويدجت مش موجود أو القناة مش جاهزة — مش مشكلة تستاهل تعطيل التشغيل.
    }
  }

  /// بتفضّي الويدجت (يرجع لحالة "افتح التطبيق واختار سورة").
  static Future<void> clear() async {
    if (!Platform.isAndroid) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('quran_widget_reciter');
      await prefs.remove('quran_widget_surah');
      await prefs.setBool('quran_widget_playing', false);
      await _channel.invokeMethod('updatePlayerWidgets');
    } catch (_) {}
  }

  /// بتستقبل أوامر الويدجت. الـ handler بيتنادى لكل أمر: toggle / next / previous.
  static void listen(void Function(String command) handler) {
    if (!Platform.isAndroid) return;
    _handler = handler;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'playerCommand') {
        final command = call.arguments;
        if (command is String) _handler?.call(command);
        return true;
      }
      return null;
    });
    _consumePending();
  }

  /// بتلغي الاستقبال (وقت ما شاشة المشغّل تتقفل).
  static void unlisten() {
    if (!Platform.isAndroid) return;
    _handler = null;
    _channel.setMethodCallHandler(null);
  }

  /// أمر جاي من الويدجت والتطبيق كان مقفول: بيتاخد أول ما الجسر يشتغل.
  static Future<void> _consumePending() async {
    try {
      final command = await _channel.invokeMethod<String>('consumePlayerCommand');
      if (command != null) _handler?.call(command);
    } catch (_) {}
  }
}
