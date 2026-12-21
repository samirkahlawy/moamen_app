import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:moamen_app/azan_scheduler_service.dart';

class CustomAzanInfo {
  const CustomAzanInfo({required this.path, required this.name});

  final String path;
  final String name;
}

enum AzanPickStatus { success, cancelled, invalidFile, error }

class AzanPickResult {
  const AzanPickResult({
    required this.status,
    this.info,
    this.isScheduled,
    this.errorMessage,
  });

  final AzanPickStatus status;
  final CustomAzanInfo? info;
  final bool? isScheduled;
  final String? errorMessage;
}

class AzanSoundService {
  const AzanSoundService._();

  static const String customPathPrefKey = 'settings_custom_azan_path';
  static const String customNamePrefKey = 'settings_custom_azan_name';

  static const MethodChannel _channel = MethodChannel(
    'com.samirkahlawy.moamenpro/azan_sound',
  );

  static const Set<String> _allowedExtensions = {
    'mp3',
    'm4a',
    'aac',
    'wav',
    'ogg',
    'oga',
    'flac',
    'opus',
    '3gp',
    'amr',
  };

  static bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  static bool get supportsCustomBackgroundPlayback => _isAndroid;

  /// إرجاع بيانات ملف الأذان المخصص إذا كان موجوداً وصالحاً، وإلا null (الافتراضي).
  static Future<CustomAzanInfo?> getCustomAzan() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString(customPathPrefKey);
    if (path == null || path.trim().isEmpty) return null;

    final file = File(path);
    if (!await file.exists() || await file.length() <= 0) {
      await prefs.remove(customPathPrefKey);
      await prefs.remove(customNamePrefKey);
      return null;
    }

    final savedName = prefs.getString(customNamePrefKey);
    final displayName = (savedName != null && savedName.trim().isNotEmpty)
        ? savedName.trim()
        : file.uri.pathSegments.last;

    return CustomAzanInfo(path: path, name: displayName);
  }

  /// اختيار ملف صوتي من الهاتف، التحقق من صلاحيته، نسخه لمسار التطبيق الدائم،
  /// ثم إعادة جدولة تنبيهات الأذان.
  static Future<AzanPickResult> pickAndSaveCustomAzan() async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
        withData: false,
      );

      if (picked == null || picked.files.isEmpty) {
        return const AzanPickResult(status: AzanPickStatus.cancelled);
      }

      final platformFile = picked.files.single;
      final sourcePath = platformFile.path;
      if (sourcePath == null || sourcePath.trim().isEmpty) {
        return const AzanPickResult(
          status: AzanPickStatus.invalidFile,
          errorMessage: 'تعذر الوصول إلى مسار الملف الصوتي المختار.',
        );
      }

      final sourceFile = File(sourcePath);
      if (!await sourceFile.exists() || await sourceFile.length() <= 0) {
        return const AzanPickResult(
          status: AzanPickStatus.invalidFile,
          errorMessage: 'الملف الصوتي المختار فارغ أو غير موجود.',
        );
      }

      final rawName = platformFile.name.trim().isNotEmpty
          ? platformFile.name.trim()
          : sourceFile.uri.pathSegments.last;

      final ext = _extractExtension(rawName);
      if (ext.isNotEmpty && !_allowedExtensions.contains(ext)) {
        return const AzanPickResult(
          status: AzanPickStatus.invalidFile,
          errorMessage: 'صيغة الملف غير مدعومة. اختر ملف صوت (مثل MP3 أو M4A أو WAV).',
        );
      }

      final supportDir = await getApplicationSupportDirectory();
      final azanDir = Directory('${supportDir.path}/azan_custom');
      if (!await azanDir.exists()) {
        await azanDir.create(recursive: true);
      }

      final safeExt = ext.isNotEmpty ? ext : 'mp3';
      final destPath =
          '${azanDir.path}/custom_azan_${DateTime.now().millisecondsSinceEpoch}.$safeExt';
      final destFile = await sourceFile.copy(destPath);

      final isPlayable = await _validateAudioFile(destFile.path);
      if (!isPlayable) {
        if (await destFile.exists()) {
          await destFile.delete();
        }
        return const AzanPickResult(
          status: AzanPickStatus.invalidFile,
          errorMessage: 'تعذر تشغيل هذا الملف الصوتي. تأكد أنه ملف صوت سليم.',
        );
      }

      // حذف الملفات القديمة بعد التأكد من سلامة الملف الجديد.
      await _cleanupOldCustomFiles(azanDir, keepPath: destFile.path);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(customPathPrefKey, destFile.path);
      await prefs.setString(customNamePrefKey, rawName);

      // Requesting permissions here matters when the user opens Settings
      // before ever opening the prayer-times screen.
      await AzanSchedulerService.requestPermissions();
      await AzanSchedulerService.scheduleUpcomingAzans();
      final isScheduled = await syncNativeSchedule();

      return AzanPickResult(
        status: AzanPickStatus.success,
        info: CustomAzanInfo(path: destFile.path, name: rawName),
        isScheduled: isScheduled,
      );
    } catch (_) {
      return const AzanPickResult(
        status: AzanPickStatus.error,
        errorMessage: 'حدث خطأ أثناء اختيار ملف الأذان. حاول مرة أخرى.',
      );
    }
  }

  /// استعادة صوت المؤذن الافتراضي وحذف الملف المخصص وإعادة جدولة الأذان.
  static Future<void> resetToDefaultAzan() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(customPathPrefKey);
    await prefs.remove(customNamePrefKey);

    try {
      final supportDir = await getApplicationSupportDirectory();
      final azanDir = Directory('${supportDir.path}/azan_custom');
      if (await azanDir.exists()) {
        await _cleanupOldCustomFiles(azanDir);
      }
    } catch (_) {}

    await stopNativeAzanIfPlaying();
    await AzanSchedulerService.scheduleUpcomingAzans();
  }

  static Future<bool> syncNativeSchedule() async {
    if (!_isAndroid) return false;
    try {
      final result = await _channel.invokeMethod<bool>(
        'syncCustomAzanSchedule',
      );
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> cancelNativeSchedule() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('cancelCustomAzanSchedule');
    } catch (_) {}
  }

  static Future<void> stopNativeAzanIfPlaying() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<bool>('stopCustomAzanPlayback');
    } catch (_) {}
  }

  static Future<bool> _validateAudioFile(String path) async {
    if (!_isAndroid) {
      final file = File(path);
      return await file.exists() && await file.length() > 0;
    }
    try {
      final valid = await _channel.invokeMethod<bool>(
        'validateAudioFile',
        {'path': path},
      );
      return valid ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _cleanupOldCustomFiles(
    Directory azanDir, {
    String? keepPath,
  }) async {
    await for (final entity in azanDir.list()) {
      if (entity is File && entity.path != keepPath) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }
  }

  static String _extractExtension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex < 0 || dotIndex == fileName.length - 1) return '';
    return fileName.substring(dotIndex + 1).toLowerCase();
  }
}
