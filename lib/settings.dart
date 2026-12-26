import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/app_icon_service.dart';
import 'package:moamen_app/azan_sound_service.dart';
import 'package:moamen_app/location_allow.dart';
import 'package:moamen_app/prayer_silent_service.dart';
import 'package:moamen_app/prayer_countdown_notification_service.dart';
import 'package:moamen_app/prayer_times_service.dart';

const String _kFastingReminderKey = 'settings_fasting_reminder_enabled';
const String _kSalawatReminderKey = 'settings_salawat_reminder_enabled';
const String _kSalawatIntervalKey = 'settings_salawat_interval_minutes';
const String _kFastingIdsKey = 'settings_fasting_notification_ids';
const String _kSalawatIdsKey = 'settings_salawat_notification_ids';

/// يعيد جدولة تذكيرات الإعدادات عند فتح التطبيق (بعد جدولة الأذان).
class SettingsNotificationBootstrap {
  const SettingsNotificationBootstrap._();

  static Future<void> restoreScheduledReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final fastingEnabled = prefs.getBool(_kFastingReminderKey) ?? false;
    final salawatEnabled = prefs.getBool(_kSalawatReminderKey) ?? false;
    final interval = prefs.getInt(_kSalawatIntervalKey) ?? 30;

    if (fastingEnabled) {
      await FastingNotificationHelper.updateFastingSchedules(true);
    }
    if (salawatEnabled) {
      await SalawatSchedulerHelper.updateSalawatSchedule(
        enabled: true,
        intervalMinutes: interval,
      );
    }
    await PrayerSilentService.rescheduleIfEnabled();
    await PrayerCountdownNotificationService.rescheduleIfEnabled();
  }
}

class IslamicSettingsScreen extends StatefulWidget {
  const IslamicSettingsScreen({super.key});

  @override
  State<IslamicSettingsScreen> createState() => _IslamicSettingsScreenState();
}

class _IslamicSettingsScreenState extends State<IslamicSettingsScreen>
    with WidgetsBindingObserver {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final List<int> _intervalOptions = const [5, 10, 20, 30, 40, 60];
  final List<int> _silentDurationOptions = const [10, 15, 20, 30, 45, 60];

  bool _isLoading = true;
  bool _fastingEnabled = false;
  bool _salawatEnabled = false;
  bool _silentEnabled = false;
  bool _prayerCountdownEnabled = false;
  bool _isPlayingTestAudio = false;
  bool _isSavingFasting = false;
  bool _isSavingSalawat = false;
  bool _isSavingSilent = false;
  bool _isSavingPrayerCountdown = false;
  bool _isCleaningSalawat = false;
  bool _hasDndPermission = true;
  bool _pendingSilentEnableAfterPermission = false;
  int _salawatInterval = 30;
  int _silentDuration = PrayerSilentService.defaultDurationMinutes;
  String _selectedAppIcon = AppIconService.options.first.id;
  CustomAzanInfo? _customAzan;
  bool _isChangingAzan = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSettings();
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _isPlayingTestAudio = false);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshDndPermissionOnResume());
    }
  }

  Future<void> _refreshDndPermissionOnResume() async {
    final granted = await PrayerSilentService.hasDndPermission();
    if (!mounted) return;
    setState(() => _hasDndPermission = granted);

    if (_pendingSilentEnableAfterPermission) {
      _pendingSilentEnableAfterPermission = false;
      if (granted) {
        await _activateSilentMode();
      } else {
        _showMessage(
          'لم يتم منح صلاحية عدم الإزعاج بعد لتفعيل الوضع الصامت.',
          isError: true,
        );
      }
    } else if (_silentEnabled && granted) {
      await PrayerSilentService.syncSchedule();
    }
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final silentEnabled = await PrayerSilentService.isEnabled();
    final prayerCountdownEnabled =
        await PrayerCountdownNotificationService.isEnabled();
    final silentDuration = await PrayerSilentService.getDurationMinutes();
    final hasDnd = PrayerSilentService.isSupportedPlatform
        ? await PrayerSilentService.hasDndPermission()
        : true;
    final selectedAppIcon = await AppIconService.selectedId();
    final customAzan = await AzanSoundService.getCustomAzan();
    if (!mounted) return;

    setState(() {
      _fastingEnabled = prefs.getBool(_kFastingReminderKey) ?? false;
      _salawatEnabled = prefs.getBool(_kSalawatReminderKey) ?? false;
      _salawatInterval = prefs.getInt(_kSalawatIntervalKey) ?? 30;
      _silentEnabled = silentEnabled;
      _prayerCountdownEnabled = prayerCountdownEnabled;
      _silentDuration = silentDuration;
      _hasDndPermission = hasDnd;
      _selectedAppIcon = selectedAppIcon;
      _customAzan = customAzan;
      _isLoading = false;
    });
  }

  Future<void> _chooseCustomAzan() async {
    if (_isChangingAzan) return;
    if (!AzanSoundService.supportsCustomBackgroundPlayback) {
      _showMessage(
        'اختيار صوت أذان من الهاتف متاح حاليًا على أندرويد فقط.',
        isError: true,
      );
      return;
    }
    setState(() => _isChangingAzan = true);
    final result = await AzanSoundService.pickAndSaveCustomAzan();
    if (!mounted) return;
    setState(() => _isChangingAzan = false);

    switch (result.status) {
      case AzanPickStatus.success:
        setState(() => _customAzan = result.info);
        _showMessage(
          result.isScheduled == true
              ? 'تم اختيار صوت الأذان وسيعمل في المواقيت القادمة.'
              : 'تم حفظ الصوت. فعّل الإشعارات والمنبّهات الدقيقة وحدد الموقع ليعمل تلقائيًا.',
          isError: result.isScheduled != true,
        );
      case AzanPickStatus.cancelled:
        break;
      case AzanPickStatus.invalidFile:
      case AzanPickStatus.error:
        _showMessage(
          result.errorMessage ?? 'تعذر استخدام الملف الصوتي. جرّب ملفًا آخر.',
          isError: true,
        );
    }
  }

  Future<void> _resetAzanSound() async {
    if (_isChangingAzan) return;
    setState(() => _isChangingAzan = true);
    await AzanSoundService.resetToDefaultAzan();
    if (!mounted) return;
    setState(() {
      _customAzan = null;
      _isChangingAzan = false;
    });
    _showMessage('تمت استعادة صوت الأذان الافتراضي.');
  }

  Future<void> _showAppIconPicker() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
        final screenHeight = MediaQuery.sizeOf(sheetContext).height;

        return SafeArea(
          top: false,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Container(
              constraints: BoxConstraints(maxHeight: screenHeight * 0.78),
              decoration: BoxDecoration(
                color: AppThemeColors.surface(isDark),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 3,
                        decoration: BoxDecoration(
                          color: AppThemeColors.muted(
                            isDark,
                          ).withValues(alpha: .35),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'اختر أيقونة التطبيق',
                      style: TextStyle(
                        color: AppThemeColors.text(isDark),
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'سيظهر التغيير في شاشة الهاتف خلال لحظات.',
                      style: TextStyle(
                        color: AppThemeColors.muted(isDark),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 18),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: AppIconService.options.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 16,
                            childAspectRatio: 1,
                          ),
                      itemBuilder: (_, index) {
                        final option = AppIconService.options[index];
                        final active = option.id == _selectedAppIcon;
                        return Semantics(
                          selected: active,
                          button: true,
                          label: 'أيقونة التطبيق ${index + 1}',
                          child: InkWell(
                            onTap: () => Navigator.pop(sheetContext, option.id),
                            borderRadius: BorderRadius.circular(22),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: active
                                      ? AppThemeColors.emerald
                                      : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: Image.asset(
                                  option.assetPath,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    if (selected == null || selected == _selectedAppIcon || !mounted) return;
    final changed = await AppIconService.select(selected);
    if (!mounted) return;
    if (changed) {
      setState(() => _selectedAppIcon = selected);
      _showMessage('تم تغيير أيقونة التطبيق');
    } else {
      _showMessage('تغيير الأيقونة متاح على أندرويد فقط.', isError: true);
    }
  }

  Future<void> _toggleFastingReminder(bool value) async {
    if (_isSavingFasting) return;
    HapticFeedback.selectionClick();

    final oldValue = _fastingEnabled;
    setState(() {
      _fastingEnabled = value;
      _isSavingFasting = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kFastingReminderKey, value);
      final scheduled = await FastingNotificationHelper.updateFastingSchedules(
        value,
      );
      // لو الصلاحية مرفوضة، المفتاح والقيمة المحفوظة بيرجعوا لحالهم
      // زي أي فشل تاني، بدل ما يفضل مفعّل من غير تنبيهات.
      if (value && !scheduled) {
        throw StateError('Notification permission was not granted');
      }
      if (!mounted) return;
      _showMessage(
        value
            ? 'تم تفعيل تذكير صيام الإثنين والخميس'
            : 'تم إيقاف تذكير صيام الإثنين والخميس',
      );
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kFastingReminderKey, oldValue);
      if (!mounted) return;
      setState(() => _fastingEnabled = oldValue);
      _showMessage('تعذر تحديث تنبيه الصيام. حاول مرة أخرى.', isError: true);
    } finally {
      if (mounted) setState(() => _isSavingFasting = false);
    }
  }

  Future<void> _toggleSalawatReminder(bool value) async {
    if (_isSavingSalawat) return;
    HapticFeedback.selectionClick();

    final oldValue = _salawatEnabled;
    setState(() {
      _salawatEnabled = value;
      _isSavingSalawat = value;
      _isCleaningSalawat = !value;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kSalawatReminderKey, value);

      if (!value) {
        // أوقف أي عملية جدولة جارية فوراً، ثم نفّذ الإلغاء بعيداً عن انتظار الواجهة.
        SalawatSchedulerHelper.invalidatePendingWork();
        if (mounted) {
          setState(() => _isSavingSalawat = false);
          _showMessage('تم إيقاف التذكير بالصلاة على النبي ﷺ');
        }
        unawaited(
          SalawatSchedulerHelper.cancelSalawatSchedules().whenComplete(() {
            if (mounted) setState(() => _isCleaningSalawat = false);
          }),
        );
        return;
      }

      final scheduled = await SalawatSchedulerHelper.updateSalawatSchedule(
        enabled: true,
        intervalMinutes: _salawatInterval,
      );
      if (!mounted) return;
      if (scheduled == 0) {
        throw StateError('No salawat notifications were scheduled');
      }
      _showMessage('تم تفعيل التذكير كل $_salawatInterval دقيقة');
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kSalawatReminderKey, oldValue);
      if (!mounted) return;
      setState(() => _salawatEnabled = oldValue);
      _showMessage(
        'تعذر تفعيل التذكير. تأكد من صلاحية الإشعارات والمنبّهات.',
        isError: true,
      );
    } finally {
      if (mounted && value) setState(() => _isSavingSalawat = false);
    }
  }

  Future<void> _updateSalawatInterval(int minutes) async {
    if (_isSavingSalawat || minutes == _salawatInterval) return;
    HapticFeedback.selectionClick();

    final oldValue = _salawatInterval;
    setState(() {
      _salawatInterval = minutes;
      _isSavingSalawat = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kSalawatIntervalKey, minutes);
      if (_salawatEnabled) {
        final scheduled = await SalawatSchedulerHelper.updateSalawatSchedule(
          enabled: true,
          intervalMinutes: minutes,
        );
        if (scheduled == 0) {
          throw StateError('No salawat notifications were scheduled');
        }
      }
      if (!mounted) return;
      _showMessage('تم ضبط التذكير كل $minutes دقيقة');
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kSalawatIntervalKey, oldValue);
      if (!mounted) return;
      setState(() => _salawatInterval = oldValue);
      _showMessage('تعذر تغيير الفاصل الزمني.', isError: true);
    } finally {
      if (mounted) setState(() => _isSavingSalawat = false);
    }
  }

  Future<void> _togglePrayerCountdown(bool value) async {
    if (_isSavingPrayerCountdown) return;
    HapticFeedback.selectionClick();

    if (value) {
      final location = await PrayerTimesService.loadStoredLocation();
      if (!mounted) return;
      if (location == null) {
        _showMessage(
          'حدد موقعك أولاً لتفعيل إشعار الصلاة القادمة.',
          isError: true,
        );
        return;
      }
    }

    final oldValue = _prayerCountdownEnabled;
    setState(() {
      _prayerCountdownEnabled = value;
      _isSavingPrayerCountdown = true;
    });

    try {
      final updated = await PrayerCountdownNotificationService.setEnabled(
        value,
      );
      if (value && !updated) {
        throw StateError('Prayer countdown notification could not be enabled');
      }
      if (!mounted) return;
      _showMessage(
        value
            ? 'تم تفعيل إشعار الصلاة القادمة'
            : 'تم إيقاف إشعار الصلاة القادمة',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _prayerCountdownEnabled = oldValue);
      _showMessage(
        'تعذر تحديث إشعار الصلاة القادمة. تأكد من السماح بالإشعارات وحاول مرة أخرى.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isSavingPrayerCountdown = false);
    }
  }

  Future<void> _toggleSilentMode(bool value) async {
    if (_isSavingSilent) return;
    HapticFeedback.selectionClick();

    if (!value) {
      final oldValue = _silentEnabled;
      setState(() {
        _silentEnabled = false;
        _isSavingSilent = true;
      });
      try {
        await PrayerSilentService.setConfig(
          enabled: false,
          durationMinutes: _silentDuration,
        );
        if (!mounted) return;
        _showMessage('تم إيقاف الوضع الصامت التلقائي عند الأذان');
      } catch (_) {
        if (!mounted) return;
        setState(() => _silentEnabled = oldValue);
        _showMessage('تعذر تحديث وضع الصامت. حاول مرة أخرى.', isError: true);
      } finally {
        if (mounted) setState(() => _isSavingSilent = false);
      }
      return;
    }

    if (!PrayerSilentService.isSupportedPlatform) {
      _showMessage(
        'ميزة تحويل الهاتف للوضع الصامت تلقائياً متاحة على أجهزة أندرويد فقط.',
        isError: true,
      );
      return;
    }

    final location = await PrayerTimesService.loadStoredLocation();
    if (!mounted) return;
    if (location == null) {
      final shouldLocate = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              backgroundColor: AppThemeColors.surface(isDark),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                'تحديد الموقع مطلوب',
                style: TextStyle(
                  color: AppThemeColors.text(isDark),
                  fontFamily: 'NotoSansArabic',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              content: Text(
                'لتفعيل الوضع الصامت عند كل أذان، يرجى تحديد موقعك أولاً لحساب مواقيت الصلاة بدقة.',
                style: TextStyle(
                  color: AppThemeColors.muted(isDark),
                  fontFamily: 'NotoSansArabic',
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(fontFamily: 'NotoSansArabic'),
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppThemeColors.emerald,
                  ),
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text(
                    'تحديد الموقع',
                    style: TextStyle(fontFamily: 'NotoSansArabic'),
                  ),
                ),
              ],
            ),
          );
        },
      );
      if (shouldLocate == true && mounted) {
        await Navigator.of(
          context,
          rootNavigator: true,
        ).push(MaterialPageRoute(builder: (_) => const LocationAllowScreen()));
      }
      return;
    }

    final hasDnd = await PrayerSilentService.hasDndPermission();
    if (!mounted) return;
    setState(() => _hasDndPermission = hasDnd);

    if (!hasDnd) {
      await _showDndPermissionDialog();
      return;
    }

    await _activateSilentMode();
  }

  Future<void> _showDndPermissionDialog() async {
    final openSettings = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: AppThemeColors.surface(isDark),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              'صلاحية عدم الإزعاج',
              style: TextStyle(
                color: AppThemeColors.text(isDark),
                fontFamily: 'NotoSansArabic',
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            content: Text(
              'يحتاج التطبيق إلى إذن الوصول إلى «عدم الإزعاج» ليتمكن من كتم المكالمات والإشعارات مع بداية كل أذان وإعادتها كما كانت بعد انتهاء المدة. صوت الأذان نفسه يظل مسموعًا في الوقت نفسه.',
              style: TextStyle(
                color: AppThemeColors.muted(isDark),
                fontFamily: 'NotoSansArabic',
                fontSize: 13,
                height: 1.55,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text(
                  'إلغاء',
                  style: TextStyle(fontFamily: 'NotoSansArabic'),
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppThemeColors.emerald,
                ),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text(
                  'منح الصلاحية',
                  style: TextStyle(fontFamily: 'NotoSansArabic'),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (openSettings == true && mounted) {
      _pendingSilentEnableAfterPermission = true;
      await PrayerSilentService.openDndSettings();
    }
  }

  Future<void> _activateSilentMode() async {
    final oldValue = _silentEnabled;
    setState(() {
      _silentEnabled = true;
      _isSavingSilent = true;
    });

    try {
      final active = await PrayerSilentService.setConfig(
        enabled: true,
        durationMinutes: _silentDuration,
      );
      if (!mounted) return;
      if (!active) {
        final hasDnd = await PrayerSilentService.hasDndPermission();
        if (!mounted) return;
        setState(() {
          _hasDndPermission = hasDnd;
          _silentEnabled = false;
        });
        _showMessage(
          hasDnd
              ? 'يرجى التأكد من تحديد الموقع أولاً.'
              : 'يرجى منح صلاحية عدم الإزعاج لتفعيل الميزة.',
          isError: true,
        );
        return;
      }
      _showMessage(
        'تم تفعيل الوضع الصامت عند الأذان لمدة ${_formatSilentDurationText(_silentDuration)}',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _silentEnabled = oldValue);
      _showMessage('تعذر تفعيل الوضع الصامت. حاول مرة أخرى.', isError: true);
    } finally {
      if (mounted) setState(() => _isSavingSilent = false);
    }
  }

  Future<void> _updateSilentDuration(int minutes) async {
    final safeMinutes = minutes.clamp(
      PrayerSilentService.minDurationMinutes,
      PrayerSilentService.maxDurationMinutes,
    );
    if (_isSavingSilent || safeMinutes == _silentDuration) return;
    HapticFeedback.selectionClick();

    final oldValue = _silentDuration;
    setState(() {
      _silentDuration = safeMinutes;
      _isSavingSilent = true;
    });

    try {
      await PrayerSilentService.setConfig(
        enabled: _silentEnabled,
        durationMinutes: safeMinutes,
      );
      if (!mounted) return;
      _showMessage(
        'تم ضبط مدة الصامت على ${_formatSilentDurationText(safeMinutes)}',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _silentDuration = oldValue);
      _showMessage('تعذر تحديث مدة الصامت.', isError: true);
    } finally {
      if (mounted) setState(() => _isSavingSilent = false);
    }
  }

  Future<void> _showCustomSilentDurationDialog() async {
    if (_isSavingSilent) return;
    int selectedMinutes = _silentDuration;

    final confirmedMinutes = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        final isDark = Theme.of(dialogContext).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: AlertDialog(
                backgroundColor: AppThemeColors.surface(isDark),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                title: Text(
                  'تحديد مدة الوضع الصامت',
                  style: TextStyle(
                    color: AppThemeColors.text(isDark),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'اختر المدة التي يبقى فيها الهاتف صامتاً بعد كل أذان',
                      style: TextStyle(
                        color: AppThemeColors.muted(isDark),
                        fontFamily: 'NotoSansArabic',
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton.filledTonal(
                          onPressed: selectedMinutes > 5
                              ? () => setDialogState(
                                  () => selectedMinutes = (selectedMinutes - 5)
                                      .clamp(5, 120),
                                )
                              : null,
                          icon: const Icon(Icons.remove_rounded),
                        ),
                        const SizedBox(width: 14),
                        Text(
                          _formatSilentDurationText(selectedMinutes),
                          style: TextStyle(
                            color: AppThemeColors.emerald,
                            fontFamily: 'NotoSansArabic',
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 14),
                        IconButton.filledTonal(
                          onPressed: selectedMinutes < 120
                              ? () => setDialogState(
                                  () => selectedMinutes = (selectedMinutes + 5)
                                      .clamp(5, 120),
                                )
                              : null,
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Slider(
                      value: selectedMinutes.clamp(5, 120).toDouble(),
                      min: 5,
                      max: 120,
                      divisions: 115,
                      activeColor: AppThemeColors.emerald,
                      label: '$selectedMinutes د',
                      onChanged: (val) =>
                          setDialogState(() => selectedMinutes = val.round()),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '5 د',
                          style: TextStyle(
                            color: AppThemeColors.muted(isDark),
                            fontFamily: 'NotoSansArabic',
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          'ساعتان (120 د)',
                          style: TextStyle(
                            color: AppThemeColors.muted(isDark),
                            fontFamily: 'NotoSansArabic',
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text(
                      'إلغاء',
                      style: TextStyle(fontFamily: 'NotoSansArabic'),
                    ),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppThemeColors.emerald,
                    ),
                    onPressed: () =>
                        Navigator.pop(dialogContext, selectedMinutes),
                    child: const Text(
                      'حفظ',
                      style: TextStyle(fontFamily: 'NotoSansArabic'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (confirmedMinutes != null && mounted) {
      await _updateSilentDuration(confirmedMinutes);
    }
  }

  String _shortSilentDurationLabel(int minutes) {
    if (minutes == 60) return 'ساعة';
    if (minutes == 120) return 'ساعتان';
    return '$minutes د';
  }

  String _formatSilentDurationText(int minutes) {
    if (minutes == 60) return 'ساعة واحدة';
    if (minutes == 120) return 'ساعتين';
    return '$minutes دقيقة';
  }

  Future<void> _playSalawatTestAudio() async {
    HapticFeedback.lightImpact();

    try {
      if (_isPlayingTestAudio) {
        await _audioPlayer.stop();
        if (mounted) setState(() => _isPlayingTestAudio = false);
        return;
      }

      setState(() => _isPlayingTestAudio = true);
      await _audioPlayer.play(AssetSource('audio/salawat.mp3'));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isPlayingTestAudio = false);
      _showMessage(
        'تعذر تشغيل الصوت. تأكد من إضافة assets/audio/salawat.mp3',
        isError: true,
      );
    }
  }

  Future<void> _shareApp() async {
    HapticFeedback.lightImpact();
    const shareText =
        'الدال على الخير كفاعله 🌿\n\n'
        'أنصحك بتنزيل تطبيق مؤمن، رفيقك اليومي للتقرب إلى الله.\n\n'
        'يحتوي التطبيق على القرآن الكريم، ومواقيت الصلاة، والأذكار، والسبحة، واتجاه القبلة.\n\n'
        'للأندرويد: https://play.google.com/store/apps/details?id=com.samirkahlawy.moamenpro&pcampaignid=web_share';

    try {
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          text: shareText,
          subject: 'تطبيق مؤمن - رفيقك اليومي',
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      await Clipboard.setData(const ClipboardData(text: shareText));
      if (mounted) _showMessage('تم نسخ نص المشاركة إلى الحافظة');
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            textDirection: TextDirection.rtl,
            style: const TextStyle(fontFamily: 'NotoSansArabic', fontSize: 13),
          ),
          backgroundColor: isError
              ? Colors.red.shade700
              : AppThemeColors.emeraldDark,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
  }

  String _shortIntervalLabel(int minutes) {
    return minutes == 60 ? 'ساعة' : '$minutes د';
  }

  String _formatIntervalLabel(int minutes) {
    return minutes == 60 ? 'كل ساعة' : 'كل $minutes دقيقة';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = AppThemeColors.background(isDark);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: bg,
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          child: _isLoading
              ? Center(
                  key: const ValueKey('loading'),
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: AppThemeColors.emerald,
                  ),
                )
              : CustomScrollView(
                  key: const ValueKey('content'),
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverAppBar(
                      pinned: true,
                      floating: false,
                      elevation: 0,
                      scrolledUnderElevation: 0,
                      backgroundColor: bg,
                      surfaceTintColor: Colors.transparent,
                      centerTitle: true,
                      leading: IconButton(
                        tooltip: 'رجوع',
                        onPressed: () => Navigator.maybePop(context),
                        icon: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: AppThemeColors.text(isDark),
                        ),
                      ),
                      title: Text(
                        'الإعدادات',
                        style: TextStyle(
                          color: AppThemeColors.text(isDark),
                          fontFamily: 'NotoSansArabic',
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          const SizedBox(height: 22),
                          _SectionLabel(title: 'المظهر', isDark: isDark),
                          const SizedBox(height: 10),
                          _SettingsPanel(
                            isDark: isDark,
                            child: Column(
                              children: [
                                _SettingRow(
                                  icon: Icons.volume_up_rounded,
                                  iconColor: const Color(0xFF167A61),
                                  title: 'صوت الأذان',
                                  subtitle: _customAzan == null
                                      ? 'الصوت الافتراضي للتطبيق'
                                      : 'الصوت المختار: ${_customAzan!.name}',
                                  onTap: _isChangingAzan
                                      ? null
                                      : _chooseCustomAzan,
                                  trailing: _isChangingAzan
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Icon(
                                          Icons.folder_open_rounded,
                                          color: AppThemeColors.muted(isDark),
                                        ),
                                ),
                                if (_customAzan != null) ...[
                                  _PanelDivider(isDark: isDark),
                                  _SettingRow(
                                    icon: Icons.restart_alt_rounded,
                                    iconColor: const Color(0xFF9A6A20),
                                    title: 'استعادة صوت الأذان الافتراضي',
                                    subtitle: 'التوقف عن استخدام الملف المختار',
                                    onTap: _isChangingAzan
                                        ? null
                                        : _resetAzanSound,
                                    trailing: Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 14,
                                      color: AppThemeColors.muted(isDark),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          _SettingsPanel(
                            isDark: isDark,
                            child: _SettingRow(
                              icon: Icons.app_shortcut_rounded,
                              iconColor: AppThemeColors.emerald,
                              title: 'أيقونة التطبيق',
                              subtitle: 'اختر الشكل الذي يظهر على شاشة الهاتف',
                              onTap: _showAppIconPicker,
                              trailing: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.asset(
                                  AppIconService.options
                                      .firstWhere(
                                        (icon) => icon.id == _selectedAppIcon,
                                      )
                                      .assetPath,
                                  width: 34,
                                  height: 34,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          _SectionLabel(
                            title: 'العبادات والتنبيهات',
                            isDark: isDark,
                          ),
                          const SizedBox(height: 10),
                          _SettingsPanel(
                            isDark: isDark,
                            child: _SettingRow(
                              icon: Icons.nights_stay_rounded,
                              iconColor: const Color(0xFF6B5CAD),
                              title: 'صيام الإثنين والخميس',
                              subtitle:
                                  'تنبيه ليلة الأحد والأربعاء بعد العشاء بـ 40 دقيقة',
                              trailing: _ModernSwitch(
                                value: _fastingEnabled,
                                loading: _isSavingFasting,
                                onChanged: _toggleFastingReminder,
                              ),
                            ),
                          ),
                          if (PrayerCountdownNotificationService
                              .isSupportedPlatform) ...[
                            const SizedBox(height: 12),
                            _SettingsPanel(
                              isDark: isDark,
                              child: _SettingRow(
                                icon: Icons.notifications_active_rounded,
                                iconColor: const Color(0xFF0E7C7B),
                                title: 'إشعار الصلاة القادمة',
                                subtitle: _prayerCountdownEnabled
                                    ? 'مفعّل · الصلاة وموعدها والعدّ التنازلي'
                                    : 'عرض الصلاة التالية والوقت المتبقي في إشعار صامت',
                                trailing: _ModernSwitch(
                                  value: _prayerCountdownEnabled,
                                  loading: _isSavingPrayerCountdown,
                                  onChanged: _togglePrayerCountdown,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          _SettingsPanel(
                            isDark: isDark,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _SettingRow(
                                  icon: Icons.volume_off_rounded,
                                  iconColor: const Color(0xFF0E7C7B),
                                  title: 'الوضع الصامت عند الأذان',
                                  subtitle: _silentEnabled
                                      ? (_hasDndPermission
                                            ? 'مفعّل · صامت من بداية كل أذان لمدة ${_formatSilentDurationText(_silentDuration)}'
                                            : 'صلاحية عدم الإزعاج مطلوبة ليعمل تلقائياً')
                                      : 'تحويل الهاتف تلقائياً إلى الصامت مع دخول كل أذان',
                                  trailing: _ModernSwitch(
                                    value: _silentEnabled,
                                    loading: _isSavingSilent,
                                    onChanged: _toggleSilentMode,
                                  ),
                                ),
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 260),
                                  curve: Curves.easeOutCubic,
                                  alignment: Alignment.topCenter,
                                  child: _silentEnabled
                                      ? Column(
                                          children: [
                                            if (!_hasDndPermission) ...[
                                              _PanelDivider(isDark: isDark),
                                              _SettingRow(
                                                icon: Icons.security_rounded,
                                                iconColor:
                                                    Colors.orange.shade700,
                                                title:
                                                    'تفعيل صلاحية عدم الإزعاج',
                                                subtitle:
                                                    'اضغط لمنح الإذن بتغيير وضع الصوت تلقائياً',
                                                onTap: () {
                                                  _pendingSilentEnableAfterPermission =
                                                      true;
                                                  PrayerSilentService.openDndSettings();
                                                },
                                                trailing: Icon(
                                                  Icons
                                                      .arrow_forward_ios_rounded,
                                                  size: 14,
                                                  color: AppThemeColors.muted(
                                                    isDark,
                                                  ),
                                                ),
                                              ),
                                            ],
                                            _PanelDivider(isDark: isDark),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                    16,
                                                    14,
                                                    16,
                                                    6,
                                                  ),
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.timer_outlined,
                                                    size: 18,
                                                    color: AppThemeColors.muted(
                                                      isDark,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    'مدة الوضع الصامت',
                                                    style: TextStyle(
                                                      color:
                                                          AppThemeColors.text(
                                                            isDark,
                                                          ),
                                                      fontFamily:
                                                          'NotoSansArabic',
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w100,
                                                    ),
                                                  ),
                                                  const Spacer(),
                                                  Text(
                                                    _formatSilentDurationText(
                                                      _silentDuration,
                                                    ),
                                                    style: TextStyle(
                                                      color: AppThemeColors
                                                          .emerald,
                                                      fontFamily:
                                                          'NotoSansArabic',
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w100,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                    14,
                                                    4,
                                                    14,
                                                    14,
                                                  ),
                                              child: Wrap(
                                                spacing: 8,
                                                runSpacing: 8,
                                                children: [
                                                  ..._silentDurationOptions.map((
                                                    m,
                                                  ) {
                                                    final active =
                                                        m == _silentDuration;
                                                    return _IntervalChip(
                                                      label:
                                                          _shortSilentDurationLabel(
                                                            m,
                                                          ),
                                                      selected: active,
                                                      enabled: !_isSavingSilent,
                                                      isDark: isDark,
                                                      onTap: () =>
                                                          _updateSilentDuration(
                                                            m,
                                                          ),
                                                    );
                                                  }),
                                                  _IntervalChip(
                                                    label:
                                                        _silentDurationOptions
                                                            .contains(
                                                              _silentDuration,
                                                            )
                                                        ? 'وقت مخصص'
                                                        : 'مخصص (${_shortSilentDurationLabel(_silentDuration)})',
                                                    selected:
                                                        !_silentDurationOptions
                                                            .contains(
                                                              _silentDuration,
                                                            ),
                                                    enabled: !_isSavingSilent,
                                                    isDark: isDark,
                                                    onTap:
                                                        _showCustomSilentDurationDialog,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                          _SectionLabel(
                            title: 'الصلاة على النبي ﷺ',
                            isDark: isDark,
                          ),
                          const SizedBox(height: 10),
                          _SettingsPanel(
                            isDark: isDark,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _SettingRow(
                                  icon: Icons.notifications_active_rounded,
                                  iconColor: const Color(0xFFC47A2A),
                                  title: 'التذكير الصوتي',
                                  subtitle: _salawatEnabled
                                      ? 'مفعّل · ${_formatIntervalLabel(_salawatInterval)}'
                                      : (_isCleaningSalawat
                                            ? 'جارٍ تنظيف التنبيهات السابقة في الخلفية'
                                            : 'تذكير دوري بالصلاة على النبي ﷺ'),
                                  trailing: _ModernSwitch(
                                    value: _salawatEnabled,
                                    loading: _isSavingSalawat,
                                    onChanged: _toggleSalawatReminder,
                                  ),
                                ),
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 260),
                                  curve: Curves.easeOutCubic,
                                  alignment: Alignment.topCenter,
                                  child: _salawatEnabled
                                      ? Column(
                                          children: [
                                            _PanelDivider(isDark: isDark),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                    16,
                                                    14,
                                                    16,
                                                    6,
                                                  ),
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.schedule_rounded,
                                                    size: 18,
                                                    color: AppThemeColors.muted(
                                                      isDark,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    'الفاصل الزمني',
                                                    style: TextStyle(
                                                      color:
                                                          AppThemeColors.text(
                                                            isDark,
                                                          ),
                                                      fontFamily:
                                                          'NotoSansArabic',
                                                      fontSize: 13.5,
                                                      fontWeight:
                                                          FontWeight.w100,
                                                    ),
                                                  ),
                                                  const Spacer(),
                                                  Text(
                                                    _formatIntervalLabel(
                                                      _salawatInterval,
                                                    ),
                                                    style: TextStyle(
                                                      color: AppThemeColors
                                                          .emerald,
                                                      fontFamily:
                                                          'NotoSansArabic',
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w100,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                    14,
                                                    4,
                                                    14,
                                                    14,
                                                  ),
                                              child: Wrap(
                                                spacing: 8,
                                                runSpacing: 8,
                                                children: _intervalOptions.map((
                                                  m,
                                                ) {
                                                  final active =
                                                      m == _salawatInterval;
                                                  return _IntervalChip(
                                                    label: _shortIntervalLabel(
                                                      m,
                                                    ),
                                                    selected: active,
                                                    enabled: !_isSavingSalawat,
                                                    isDark: isDark,
                                                    onTap: () =>
                                                        _updateSalawatInterval(
                                                          m,
                                                        ),
                                                  );
                                                }).toList(),
                                              ),
                                            ),
                                            _PanelDivider(isDark: isDark),
                                            _SettingRow(
                                              icon: _isPlayingTestAudio
                                                  ? Icons.stop_circle_rounded
                                                  : Icons
                                                        .play_circle_fill_rounded,
                                              iconColor: AppThemeColors.emerald,
                                              title: _isPlayingTestAudio
                                                  ? 'إيقاف الصوت'
                                                  : 'تجربة الصوت',
                                              subtitle:
                                                  'اسمع التسجيل قبل تفعيل التذكير',
                                              onTap: _playSalawatTestAudio,
                                              trailing: AnimatedSwitcher(
                                                duration: const Duration(
                                                  milliseconds: 200,
                                                ),
                                                child: Icon(
                                                  _isPlayingTestAudio
                                                      ? Icons.graphic_eq_rounded
                                                      : Icons
                                                            .headphones_rounded,
                                                  key: ValueKey(
                                                    _isPlayingTestAudio,
                                                  ),
                                                  color: AppThemeColors.emerald,
                                                ),
                                              ),
                                            ),
                                          ],
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                          _SectionLabel(title: 'عن التطبيق', isDark: isDark),
                          const SizedBox(height: 10),
                          _SettingsPanel(
                            isDark: isDark,
                            child: _SettingRow(
                              icon: Icons.ios_share_rounded,
                              iconColor: const Color(0xFF3A7AAD),
                              title: 'مشاركة التطبيق',
                              subtitle: 'الدال على الخير كفاعله',
                              onTap: _shareApp,
                              trailing: Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 14,
                                color: AppThemeColors.muted(isDark),
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, required this.isDark});

  final String title;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: TextStyle(
          color: AppThemeColors.muted(isDark),
          fontFamily: 'NotoSansArabic',
          fontSize: 12,
          fontWeight: FontWeight.w100,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({required this.isDark, required this.child});

  final bool isDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppThemeColors.surface(isDark),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.black.withValues(alpha: 0.04),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF142D26).withValues(alpha: 0.045),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
      ),
      child: child,
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.iconColor = AppThemeColors.emerald,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: isDark ? 0.18 : 0.11),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: iconColor, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: AppThemeColors.text(isDark),
                        fontFamily: 'NotoSansArabic',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w100,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: AppThemeColors.muted(isDark),
                        fontFamily: 'NotoSansArabic',
                        fontSize: 11.2,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 10), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

class _IntervalChip extends StatelessWidget {
  const _IntervalChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: selected
                  ? AppThemeColors.emerald
                  : (isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : const Color(0xFFF2F5F4)),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected
                    ? AppThemeColors.emerald
                    : (isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : Colors.black.withValues(alpha: 0.06)),
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppThemeColors.text(isDark),
                fontFamily: 'NotoSansArabic',
                fontSize: 12.5,
                fontWeight: FontWeight.w100,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModernSwitch extends StatelessWidget {
  const _ModernSwitch({
    required this.value,
    required this.onChanged,
    this.loading = false,
  });

  final bool value;
  final bool loading;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor = value
        ? AppThemeColors.emerald.withOpacity(0.18)
        : isDark
        ? const Color(0xFF3D413D)
        : const Color(0xFFE7E9E7);
    final borderColor = value
        ? AppThemeColors.emerald
        : isDark
        ? const Color(0xFF616C64)
        : const Color(0xFFBFC7C3);
    final knobColor = value
        ? AppThemeColors.emerald
        : isDark
        ? const Color(0xFFB7C1B4)
        : const Color(0xFFF8FAF8);
    final knobShadow = value
        ? Colors.black.withValues(alpha: 0.08)
        : isDark
        ? Colors.black.withValues(alpha: 0.15)
        : Colors.black.withValues(alpha: 0.08);

    return Semantics(
      toggled: value,
      button: true,
      child: GestureDetector(
        onTap: loading ? null : () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: 56,
          height: 32,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: trackColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor, width: 1.2),
          ),
          child: loading
              ? const Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppThemeColors.emerald,
                      ),
                    ),
                  ),
                )
              : AnimatedAlign(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: value
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: knobColor,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: borderColor, width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: knobShadow,
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _PanelDivider extends StatelessWidget {
  const _PanelDivider({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 68,
      endIndent: 14,
      color: isDark
          ? Colors.white.withValues(alpha: 0.06)
          : Colors.black.withValues(alpha: 0.05),
    );
  }
}

class FastingNotificationHelper {
  const FastingNotificationHelper._();

  static const String _channelId = 'fasting_reminder_channel_v3';
  static const String _channelName = 'تنبيهات صيام الإثنين والخميس';
  static const int _firstId = 8100;
  static const int _maxIds = 40;

  /// بيرجع false لو صلاحية الإشعارات مرفوضة، عشان الشاشة ترجّع المفتاح لحاله.
  static Future<bool> updateFastingSchedules(bool enabled) async {
    final notifications = FlutterLocalNotificationsPlugin();
    final prefs = await SharedPreferences.getInstance();
    await _cancelIdRange(
      notifications,
      prefs,
      preferenceKey: _kFastingIdsKey,
      firstId: _firstId,
      maxCount: _maxIds,
    );
    if (!enabled) return true;

    final permissionGranted = await _requestNotificationPermissions(
      notifications,
    );
    if (!permissionGranted) return false;

    await _ensureChannel(
      notifications,
      id: _channelId,
      name: _channelName,
      description: 'تذكير بصيام الاثنين والخميس بعد العشاء',
    );

    final location = await PrayerTimesService.loadStoredLocation();
    final now = DateTime.now();
    final ids = <int>[];
    int nextId = _firstId;

    for (int dayOffset = 0; dayOffset < 60; dayOffset++) {
      final date = DateTime(
        now.year,
        now.month,
        now.day,
      ).add(Duration(days: dayOffset));
      if (date.weekday != DateTime.sunday &&
          date.weekday != DateTime.wednesday) {
        continue;
      }

      final isMondayReminder = date.weekday == DateTime.sunday;
      final scheduledId = nextId++;
      if (scheduledId >= _firstId + _maxIds) break;

      final didSchedule = await _scheduleForNightBefore(
        notifications: notifications,
        location: location,
        date: date,
        notificationId: scheduledId,
        title: isMondayReminder
            ? 'تذكير بصيام غداً الاثنين'
            : 'تذكير بصيام غداً الخميس',
        body: isMondayReminder
            ? 'نذكّرك بنية صيام يوم الاثنين. تقبل الله طاعتك.'
            : 'نذكّرك بنية صيام يوم الخميس. تقبل الله طاعتك.',
      );
      if (didSchedule) ids.add(scheduledId);
    }

    await prefs.setStringList(_kFastingIdsKey, ids.map((id) => '$id').toList());
    return true;
  }

  static Future<bool> _scheduleForNightBefore({
    required FlutterLocalNotificationsPlugin notifications,
    required StoredPrayerLocation? location,
    required DateTime date,
    required int notificationId,
    required String title,
    required String body,
  }) async {
    final now = DateTime.now();
    final DateTime ishaTime;

    if (location != null) {
      final dailyTimes = PrayerTimesService.buildForLocation(
        location,
        now: date,
      );
      ishaTime = dailyTimes.itemFor(PrayerTimeType.isha).time;
    } else {
      ishaTime = DateTime(date.year, date.month, date.day, 20);
    }

    final reminderTime = ishaTime.add(const Duration(minutes: 40));
    if (!reminderTime.isAfter(now)) return false;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: 'تذكير بصيام الاثنين والخميس بعد العشاء',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );

    await _safeZonedSchedule(
      notifications: notifications,
      id: notificationId,
      title: title,
      body: body,
      date: reminderTime,
      details: details,
      payload: 'fasting_reminder',
    );
    return true;
  }
}

class SalawatSchedulerHelper {
  const SalawatSchedulerHelper._();

  static const String _channelId = 'salawat_human_voice_v4';
  static const String _channelName = 'التذكير بالصلاة على النبي ﷺ';
  static const int _firstId = 9200;

  // أقل من حد iOS للتنبيهات المعلّقة، ويعاد ملؤها عند فتح التطبيق.
  static const int _maxScheduled = 60;
  static int _operationEpoch = 0;

  static void invalidatePendingWork() {
    _operationEpoch++;
  }

  static Future<void> cancelSalawatSchedules() async {
    invalidatePendingWork();
    final notifications = FlutterLocalNotificationsPlugin();
    final prefs = await SharedPreferences.getInstance();
    await _cancelSavedIds(notifications, prefs, preferenceKey: _kSalawatIdsKey);
  }

  static Future<int> updateSalawatSchedule({
    required bool enabled,
    required int intervalMinutes,
  }) async {
    final operation = ++_operationEpoch;
    final notifications = FlutterLocalNotificationsPlugin();
    final prefs = await SharedPreferences.getInstance();

    // لا نُلغي نطاقاً كاملاً من المعرفات. نلغي فقط ما تم حفظه فعلياً،
    // لتجنب إغراق الـ MethodChannel وإحداث تقطيع ملحوظ في الواجهة.
    await _cancelSavedIds(notifications, prefs, preferenceKey: _kSalawatIdsKey);
    if (!enabled || operation != _operationEpoch) return 0;

    final permissionGranted = await _requestNotificationPermissions(
      notifications,
    );
    if (!permissionGranted || operation != _operationEpoch) return 0;

    await _ensureChannel(
      notifications,
      id: _channelId,
      name: _channelName,
      description: 'تذكير صوتي بالصلاة على النبي ﷺ',
      sound: const RawResourceAndroidNotificationSound('salawat'),
    );

    final safeInterval = intervalMinutes.clamp(5, 60);
    final ids = <int>[];
    final start = DateTime.now();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: 'تذكير صوتي بالصلاة على النبي ﷺ',
        importance: Importance.high,
        priority: Priority.high,
        playSound: true,
        sound: RawResourceAndroidNotificationSound('salawat'),
        enableVibration: true,
        category: AndroidNotificationCategory.reminder,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
        sound: 'salawat.mp3',
      ),
    );

    for (int index = 1; index <= _maxScheduled; index++) {
      if (operation != _operationEpoch) break;

      // راجع القيمة المحفوظة دورياً حتى لا تكمل جدولة تنبيهات بعد الإيقاف.
      if (index == 1 || index % 6 == 0) {
        await prefs.reload();
        if (!(prefs.getBool(_kSalawatReminderKey) ?? false)) break;
      }

      final id = _firstId + index;
      final date = start.add(Duration(minutes: safeInterval * index));
      final didSchedule = await _safeZonedSchedule(
        notifications: notifications,
        id: id,
        title: 'صلِّ على النبي ﷺ',
        body: 'اللهم صل وسلم وبارك على سيدنا محمد',
        date: date,
        details: details,
        payload: 'salawat_reminder',
      );
      if (didSchedule) ids.add(id);

      // حفظ تدريجي يجعل الإلغاء موثوقاً حتى لو أُغلقت الصفحة أثناء الجدولة.
      if (index % 6 == 0 || index == _maxScheduled) {
        await prefs.setStringList(
          _kSalawatIdsKey,
          ids.map((id) => '$id').toList(),
        );
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
    }

    await prefs.setStringList(_kSalawatIdsKey, ids.map((id) => '$id').toList());
    return ids.length;
  }
}

Future<bool> _requestNotificationPermissions(
  FlutterLocalNotificationsPlugin notifications,
) async {
  bool granted = true;
  final android = notifications
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  final androidResult = await android?.requestNotificationsPermission();
  if (androidResult == false) granted = false;

  // عدم منح exact alarm لا يمنعنا من العمل، لأن الجدولة لديها fallback تقريبي.
  await android?.requestExactAlarmsPermission();

  final ios = notifications
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();
  final iosResult = await ios?.requestPermissions(
    alert: true,
    badge: true,
    sound: true,
  );
  if (iosResult == false) granted = false;
  return granted;
}

Future<void> _ensureChannel(
  FlutterLocalNotificationsPlugin notifications, {
  required String id,
  required String name,
  required String description,
  RawResourceAndroidNotificationSound? sound,
}) async {
  final android = notifications
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  if (android == null) return;

  await android.createNotificationChannel(
    AndroidNotificationChannel(
      id,
      name,
      description: description,
      importance: Importance.high,
      playSound: true,
      sound: sound,
      enableVibration: true,
    ),
  );
}

/// يلغي فقط المعرفات التي جرى جدولتها وحفظها فعلياً.
/// الإلغاء تسلسلي وخفيف لتجنب ضغط عشرات الاستدعاءات على MethodChannel دفعة واحدة.
Future<void> _cancelSavedIds(
  FlutterLocalNotificationsPlugin notifications,
  SharedPreferences prefs, {
  required String preferenceKey,
}) async {
  final ids = (prefs.getStringList(preferenceKey) ?? const <String>[])
      .map(int.tryParse)
      .whereType<int>()
      .toSet()
      .toList(growable: false);

  // امسح القائمة أولاً، وبذلك أي ضغطة إيقاف لاحقة لن تعيد نفس الحمل.
  await prefs.remove(preferenceKey);
  for (int index = 0; index < ids.length; index++) {
    await notifications.cancel(id: ids[index]);
    if (index % 6 == 5) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
  }
}

/// يلغي نطاقاً معروفاً من المعرفات على دفعات متوازية لتفادي التعليق.
Future<void> _cancelIdRange(
  FlutterLocalNotificationsPlugin notifications,
  SharedPreferences prefs, {
  required String preferenceKey,
  required int firstId,
  required int maxCount,
}) async {
  final savedIds = prefs.getStringList(preferenceKey) ?? const <String>[];
  final ids = <int>{
    for (final value in savedIds)
      if (int.tryParse(value) != null) int.parse(value),
    for (int i = 1; i <= maxCount; i++) firstId + i,
  }.toList();

  const batchSize = 24;
  for (int i = 0; i < ids.length; i += batchSize) {
    final end = (i + batchSize < ids.length) ? i + batchSize : ids.length;
    await Future.wait([
      for (int j = i; j < end; j++) notifications.cancel(id: ids[j]),
    ]);
    await Future<void>.delayed(Duration.zero);
  }

  await prefs.remove(preferenceKey);
}

Future<bool> _safeZonedSchedule({
  required FlutterLocalNotificationsPlugin notifications,
  required int id,
  required String title,
  required String body,
  required DateTime date,
  required NotificationDetails details,
  required String payload,
}) async {
  final scheduledDate = tz.TZDateTime.from(date, tz.local);

  try {
    await notifications.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: payload,
    );
    return true;
  } catch (_) {
    try {
      await notifications.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
      return true;
    } catch (_) {
      // تجاهل فشل جدولة تنبيه واحد حتى لا تفشل العملية بالكامل.
      return false;
    }
  }
}
