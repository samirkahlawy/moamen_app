import 'dart:developer';
import 'dart:io';
import 'package:flutter/services.dart';

class WidgetUpdateService {
  static const MethodChannel _channel =
      MethodChannel('com.samirkahlawy.moamenpro/widget');

  static Future<void> updateWidgets() async {
    // الـ channel متاح فقط على Android — على غيره نتجاهل بصمت.
    if (!Platform.isAndroid) return;

    try {
      await _channel.invokeMethod('updateWidgets');
      log('Widgets update requested successfully.');
    } on MissingPluginException {
      // الـ channel مش مسجّل بعد (مثلاً وقت الـ splash أو في tests).
      log('Widget channel not available yet — skipped.');
    } on PlatformException catch (e) {
      log('Failed to update widgets: ${e.message}');
    }
  }
}
