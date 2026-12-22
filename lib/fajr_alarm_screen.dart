import 'dart:ui' show FontFeature;

import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/azan_scheduler_service.dart';
import 'package:moamen_app/fajr_alarm_service.dart';
import 'package:moamen_app/prayer_times_service.dart';

const String _font = 'NotoSansArabic';

/// الأرقام عربية-هندية زي باقي التطبيق.
String _arabicDigits(Object value) {
  const western = '0123456789';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  final buffer = StringBuffer();
  for (final rune in value.toString().runes) {
    final char = String.fromCharCode(rune);
    final index = western.indexOf(char);
    buffer.write(index == -1 ? char : arabic[index]);
  }
  return buffer.toString();
}

/// شكل الكارت الموحّد: حد رفيع في الدارك، ظل ناعم في اللايت، ومش الاتنين مع بعض.
BoxDecoration _cardBox(
  FajrAlarmColors palette, {
  Color? color,
  double radius = 24,
}) {
  final border = palette.border;
  final shadow = palette.shadow;
  return BoxDecoration(
    color: color ?? palette.card,
    borderRadius: BorderRadius.circular(radius),
    border: border.a == 0 ? null : Border.all(color: border),
    boxShadow: shadow.a == 0
        ? null
        : [
            BoxShadow(
              color: shadow,
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
  );
}

/// شاشة منبّه الصلاة: قايمة منبّهات + محرّر سفلي، بنفس لغة المرجع.
class FajrAlarmScreen extends StatefulWidget {
  const FajrAlarmScreen({super.key});

  @override
  State<FajrAlarmScreen> createState() => _FajrAlarmScreenState();
}

class _FajrAlarmScreenState extends State<FajrAlarmScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );

  List<FajrAlarm> _alarms = const [];
  DailyPrayerTimes? _daily;
  bool _loading = true;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _enter.dispose();
    // مفيش صوت يفضل شغال بعد ما نسيب الشاشة.
    FajrAlarmService.stopTonePreview();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      FajrAlarmService.stopTonePreview();
    }
  }

  Future<void> _load() async {
    final alarms = await FajrAlarmService.loadAlarms();
    var daily = PrayerTimesService.getCachedToday();
    daily ??= await PrayerTimesService.loadToday();
    if (!mounted) return;
    setState(() {
      _alarms = alarms;
      _daily = daily;
      _loading = false;
    });
    _enter.forward(from: 0);
  }

  Future<void> _save(List<FajrAlarm> alarms) async {
    setState(() => _alarms = alarms);
    await AzanSchedulerService.requestPermissions();
    await FajrAlarmService.saveAlarms(alarms);
  }

  Future<void> _openEditor([FajrAlarm? existing]) async {
    final result = await showGeneralDialog<_EditorResult>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 280),
      // showGeneralDialog uses a RawDialogRoute, so it does not provide a
      // Material ancestor automatically. The editor contains InkWell widgets.
      pageBuilder: (_, __, ___) => Material(
        type: MaterialType.transparency,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: _FajrAlarmEditor(alarm: existing, daily: _daily),
        ),
      ),
      transitionBuilder: (context, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.08),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
    if (result == null || !mounted) return;

    if (result.deleted) {
      await _save(_alarms.where((item) => item.id != result.alarmId).toList());
      return;
    }

    final alarm = result.alarm;
    if (alarm == null) return;
    final next = [..._alarms];
    final index = next.indexWhere((item) => item.id == alarm.id);
    if (index == -1) {
      next.add(alarm);
    } else {
      next[index] = alarm;
    }
    await _save(next);
  }

  String _headerSubtitle() {
    if (_alarms.isEmpty) return 'اعمل منبّه قبل الصلاة وخُد وقتك في الاستعداد.';
    final enabled = _alarms.where((alarm) => alarm.enabled).toList();
    if (enabled.isEmpty) return 'كل المنبّهات متوقفة دلوقتي.';

    DateTime? soonest;
    for (final alarm in enabled) {
      final fireAt = _nextFireTime(alarm, _daily);
      if (fireAt != null && (soonest == null || fireAt.isBefore(soonest))) {
        soonest = fireAt;
      }
    }
    if (soonest == null) return '${_arabicDigits(enabled.length)} منبّه شغال.';
    return 'المنبّه التالي خلال '
        '${_durationLabel(soonest.difference(DateTime.now()))}';
  }

  @override
  Widget build(BuildContext context) =>
      _AnimatedPalette(builder: _buildContent);

  Widget _buildContent(BuildContext context, FajrAlarmColors palette) {
    final atLimit = _alarms.length >= FajrAlarmService.maxAlarms;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: palette.background,
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: atLimit
            ? null
            : SizedBox(
                width: 64,
                height: 64,
                child: FloatingActionButton(
                  onPressed: () => _openEditor(),
                  backgroundColor: palette.accent,
                  foregroundColor: palette.onAccent,
                  elevation: 0,
                  shape: const CircleBorder(),
                  child: const Icon(Icons.add_rounded, size: 32),
                ),
              ),
        body: SafeArea(
          bottom: false,
          child: _loading
              ? Center(child: CircularProgressIndicator(color: palette.accent))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 136),
                  children: [
                    _Stagger(
                      index: 0,
                      controller: _enter,
                      child: _Header(
                        palette: palette,
                        subtitle: _headerSubtitle(),
                        onBack: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_alarms.isEmpty)
                      _Stagger(
                        index: 1,
                        controller: _enter,
                        child: _EmptyState(
                          palette: palette,
                          onCreate: () => _openEditor(),
                        ),
                      )
                    else
                      for (var i = 0; i < _alarms.length; i++) ...[
                        _Stagger(
                          index: i + 1,
                          controller: _enter,
                          child: _AlarmTile(
                            alarm: _alarms[i],
                            fireAt: _nextFireTime(_alarms[i], _daily),
                            palette: palette,
                            onToggle: (value) => _save(
                              _alarms
                                  .map(
                                    (item) => item.id == _alarms[i].id
                                        ? item.copyWith(enabled: value)
                                        : item,
                                  )
                                  .toList(),
                            ),
                            onTap: () => _openEditor(_alarms[i]),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                  ],
                ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════
//  حساب الوقت
// ════════════════════════════════════════════════════════════════════

PrayerTimeType _prayerTypeOf(String key) => switch (key) {
  'dhuhr' => PrayerTimeType.dhuhr,
  'asr' => PrayerTimeType.asr,
  'maghrib' => PrayerTimeType.maghrib,
  'isha' => PrayerTimeType.isha,
  _ => PrayerTimeType.fajr,
};

/// أقرب مرة هيرن فيها المنبّه، أو null لو المواقيت مش محمّلة.
DateTime? _nextFireTime(
  FajrAlarm alarm,
  DailyPrayerTimes? daily, {
  DateTime? from,
}) {
  if (daily == null) return null;
  final now = from ?? DateTime.now();
  final type = _prayerTypeOf(alarm.prayerType);
  for (var offset = 0; offset < 3; offset++) {
    final day = DateTime(now.year, now.month, now.day + offset);
    final prayerTime = PrayerTimesService.buildForLocation(
      daily.location,
      now: day,
    ).itemFor(type).time;
    final fireAt = prayerTime.subtract(Duration(minutes: alarm.minutesBefore));
    if (fireAt.isAfter(now)) return fireAt;
  }
  return null;
}

({String hour, String minute, String period}) _clockParts(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  return (
    hour: _arabicDigits(hour),
    minute: _arabicDigits(time.minute.toString().padLeft(2, '0')),
    period: time.hour < 12 ? 'ص' : 'م',
  );
}

String _durationLabel(Duration duration) {
  final value = duration.isNegative ? Duration.zero : duration;
  final hours = value.inHours;
  final minutes = value.inMinutes % 60;
  String hoursText(int count) => count == 1
      ? 'ساعة'
      : (count == 2 ? 'ساعتين' : '${_arabicDigits(count)} ساعات');
  String minutesText(int count) => count == 1
      ? 'دقيقة'
      : (count == 2 ? 'دقيقتين' : '${_arabicDigits(count)} دقيقة');
  if (hours > 0 && minutes > 0) {
    return '${hoursText(hours)} و${minutesText(minutes)}';
  }
  if (hours > 0) return hoursText(hours);
  if (minutes > 0) return minutesText(minutes);
  return 'أقل من دقيقة';
}

// ════════════════════════════════════════════════════════════════════
//  أجزاء الشاشة
// ════════════════════════════════════════════════════════════════════

class _Header extends StatelessWidget {
  const _Header({
    required this.palette,
    required this.subtitle,
    required this.onBack,
  });

  final FajrAlarmColors palette;
  final String subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              'المنبّه',
              maxLines: 1,
              style: TextStyle(
                color: palette.text,
                fontFamily: _font,
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                height: 1.2,
              ),
            ),
          ),
          _RoundButton(
            palette: palette,
            icon: Icons.chevron_right_rounded,
            onTap: onBack,
            tooltip: 'رجوع',
          ),
        ],
      ),
      const SizedBox(height: 8),
      Text(
        subtitle,
        style: TextStyle(
          color: palette.muted,
          fontFamily: _font,
          fontSize: 13,
          height: 1.6,
        ),
      ),
    ],
  );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.palette,
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  final FajrAlarmColors palette;
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Container(
      width: 48,
      height: 48,
      decoration: _cardBox(palette, radius: 24),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Icon(icon, color: palette.text, size: 24),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.palette, required this.onCreate});

  final FajrAlarmColors palette;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 48),
    child: Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: _cardBox(palette, radius: 48),
          child: Icon(Icons.alarm_rounded, color: palette.accentText, size: 40),
        ),
        const SizedBox(height: 24),
        Text(
          'لسه مفيش منبّه',
          style: TextStyle(
            color: palette.text,
            fontFamily: _font,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'حدّد وقت قبل الصلاة والنغمة اللي تحب تصحى عليها.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.muted,
              fontFamily: _font,
              fontSize: 13,
              height: 1.7,
            ),
          ),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: onCreate,
          style: FilledButton.styleFrom(
            backgroundColor: palette.accent,
            foregroundColor: palette.onAccent,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            minimumSize: const Size(0, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: const Text(
            'أضف أول منبّه',
            style: TextStyle(
              fontFamily: _font,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
      ],
    ),
  );
}

class _AlarmTile extends StatelessWidget {
  const _AlarmTile({
    required this.alarm,
    required this.fireAt,
    required this.palette,
    required this.onToggle,
    required this.onTap,
  });

  final FajrAlarm alarm;
  final DateTime? fireAt;
  final FajrAlarmColors palette;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = alarm.enabled;
    final clock = fireAt == null ? null : _clockParts(fireAt!);
    final timeColor = enabled ? palette.text : palette.muted;

    return Material(
      color: palette.card,
      elevation: palette.shadow.a == 0 ? 0 : 6,
      shadowColor: palette.shadow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(
          color: palette.border,
          width: palette.border.a == 0 ? 0 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          clock == null
                              ? '--:--'
                              : '${clock.hour}:${clock.minute}',
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            color: timeColor,
                            fontFamily: _font,
                            fontSize: 52,
                            fontWeight: FontWeight.w700,
                            height: 1,
                            letterSpacing: -1.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8, right: 8),
                          child: Text(
                            clock?.period ?? '',
                            style: TextStyle(
                              color: timeColor,
                              fontFamily: _font,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'كل يوم • ${alarm.offsetLabel}',
                      style: TextStyle(
                        color: palette.muted,
                        fontFamily: _font,
                        fontSize: 12.5,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _AlarmSwitch(
                palette: palette,
                value: enabled,
                onChanged: onToggle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlarmSwitch extends StatelessWidget {
  const _AlarmSwitch({
    required this.palette,
    required this.value,
    required this.onChanged,
  });

  final FajrAlarmColors palette;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Switch(
    value: value,
    onChanged: onChanged,
    thumbColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? palette.onAccent
          : palette.muted,
    ),
    trackColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? palette.accent
          : palette.trackOff,
    ),
    trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
  );
}

// ════════════════════════════════════════════════════════════════════
//  المحرّر
// ════════════════════════════════════════════════════════════════════

class _EditorResult {
  const _EditorResult.save(this.alarm) : deleted = false, alarmId = null;
  const _EditorResult.delete(this.alarmId) : deleted = true, alarm = null;

  final FajrAlarm? alarm;
  final String? alarmId;
  final bool deleted;
}

class _FajrAlarmEditor extends StatefulWidget {
  const _FajrAlarmEditor({this.alarm, required this.daily});

  final FajrAlarm? alarm;
  final DailyPrayerTimes? daily;

  @override
  State<_FajrAlarmEditor> createState() => _FajrAlarmEditorState();
}

class _FajrAlarmEditorState extends State<_FajrAlarmEditor> {
  late final String _id =
      widget.alarm?.id ?? DateTime.now().microsecondsSinceEpoch.toString();
  late int _minutes = widget.alarm?.minutesBefore ?? 20;
  late String _toneId = widget.alarm?.toneId ?? 'system';
  late String _prayerType = widget.alarm?.prayerType ?? 'fajr';
  late bool _enabled = widget.alarm?.enabled ?? true;
  String? _customTonePath;
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    _customTonePath = widget.alarm?.customTonePath;
  }

  @override
  void dispose() {
    // الخروج من المحرّر بيسكّت أي معاينة شغالة.
    FajrAlarmService.stopTonePreview();
    super.dispose();
  }

  FajrAlarm get _draft => FajrAlarm(
    id: _id,
    minutesBefore: _minutes,
    toneId: _toneId,
    prayerType: _prayerType,
    customTonePath: _customTonePath,
    enabled: _enabled,
  );

  Future<void> _pickTone() async {
    setState(() => _picking = true);
    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.audio);
      final path = picked?.files.single.path;
      if (path == null) return;
      final savedPath = await FajrAlarmService.persistCustomTone(path);
      if (savedPath != null && mounted) {
        setState(() {
          _toneId = 'custom';
          _customTonePath = savedPath;
        });
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _openTonePicker() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      ),
      builder: (sheetContext) => _AnimatedPalette(
        builder: (context, palette) => _ToneSheet(
          palette: palette,
          selected: _toneId,
          customTonePath: _customTonePath,
          onChanged: (value) => setState(() => _toneId = value),
          onPickCustom: () {
            Navigator.of(sheetContext).pop();
            unawaited(_pickToneThenPreview());
          },
        ),
      ),
    );
    await FajrAlarmService.stopTonePreview();
  }

  /// بعد ما يختار ملف من جهازه، بنشغّله مرة واحدة عشان يسمعه.
  Future<void> _pickToneThenPreview() async {
    await _pickTone();
    if (!mounted || _toneId != 'custom') return;
    await FajrAlarmService.previewTone(
      toneId: 'custom',
      customTonePath: _customTonePath,
    );
  }

  String _subtitle(DateTime? fireAt) {
    if (fireAt == null) {
      return 'المواقيت مش محمّلة، افتح التطبيق بعد ما تحدّد موقعك.';
    }
    final clock = _clockParts(fireAt);
    return 'هيرن ${clock.hour}:${clock.minute} ${clock.period}، '
        '${_draft.offsetLabel}';
  }

  @override
  Widget build(BuildContext context) =>
      _AnimatedPalette(builder: _buildContent);

  Widget _buildContent(BuildContext context, FajrAlarmColors palette) {
    final fireAt = _nextFireTime(_draft, widget.daily);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: palette.sheet,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              24,
              12,
              24,
              MediaQuery.viewInsetsOf(context).bottom +
                  MediaQuery.paddingOf(context).bottom +
                  24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.trackOff,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _EditorHeader(
                  palette: palette,
                  title: widget.alarm == null ? 'منبّه جديد' : 'تعديل المنبّه',
                  onCancel: () => Navigator.pop(context),
                  onDone: () =>
                      Navigator.pop(context, _EditorResult.save(_draft)),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    _subtitle(fireAt),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.muted,
                      fontFamily: _font,
                      fontSize: 12.5,
                      height: 1.6,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _TimeCard(
                  palette: palette,
                  fireAt: fireAt,
                  offsetLabel: _draft.offsetLabel,
                ),
                const SizedBox(height: 16),
                _PrayerPills(
                  palette: palette,
                  value: _prayerType,
                  onChanged: (value) => setState(() => _prayerType = value),
                ),
                const SizedBox(height: 16),
                _TimingCard(
                  palette: palette,
                  minutes: _minutes,
                  onChanged: (value) =>
                      setState(() => _minutes = value.clamp(0, 720).toInt()),
                ),
                const SizedBox(height: 16),
                _WakeCard(
                  palette: palette,
                  toneLabel: _draft.toneLabel,
                  enabled: _enabled,
                  picking: _picking,
                  onEnabled: (value) => setState(() => _enabled = value),
                  onTone: _picking ? null : _openTonePicker,
                  onDelete: widget.alarm == null
                      ? null
                      : () => Navigator.pop(context, _EditorResult.delete(_id)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditorHeader extends StatelessWidget {
  const _EditorHeader({
    required this.palette,
    required this.title,
    required this.onCancel,
    required this.onDone,
  });

  final FajrAlarmColors palette;
  final String title;
  final VoidCallback onCancel;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      minimumSize: const Size(48, 48),
      tapTargetSize: MaterialTapTargetSize.padded,
    );
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            title,
            style: TextStyle(
              color: palette.text,
              fontFamily: _font,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: onCancel,
                style: style,
                child: Text(
                  'إلغاء',
                  style: TextStyle(
                    color: palette.accentText,
                    fontFamily: _font,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: onDone,
                style: style,
                child: Text(
                  'تم',
                  style: TextStyle(
                    color: palette.accentText,
                    fontFamily: _font,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimeCard extends StatelessWidget {
  const _TimeCard({
    required this.palette,
    required this.fireAt,
    required this.offsetLabel,
  });

  final FajrAlarmColors palette;
  final DateTime? fireAt;
  final String offsetLabel;

  @override
  Widget build(BuildContext context) {
    final clock = fireAt == null ? null : _clockParts(fireAt!);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: _cardBox(palette, color: palette.sheetCard),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                clock == null ? '--:--' : '${clock.hour}:${clock.minute}',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  color: palette.text,
                  fontFamily: _font,
                  fontSize: 64,
                  fontWeight: FontWeight.w700,
                  height: 1,
                  letterSpacing: -2,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8, right: 8),
                child: Text(
                  clock?.period ?? '',
                  style: TextStyle(
                    color: palette.muted,
                    fontFamily: _font,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            offsetLabel,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.muted,
              fontFamily: _font,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerPills extends StatelessWidget {
  const _PrayerPills({
    required this.palette,
    required this.value,
    required this.onChanged,
  });

  final FajrAlarmColors palette;
  final String value;
  final ValueChanged<String> onChanged;

  static const _prayers = <({String id, String label})>[
    (id: 'fajr', label: 'الفجر'),
    (id: 'dhuhr', label: 'الظهر'),
    (id: 'asr', label: 'العصر'),
    (id: 'maghrib', label: 'المغرب'),
    (id: 'isha', label: 'العشاء'),
  ];

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var index = 0; index < _prayers.length; index++) ...[
        if (index > 0) const SizedBox(width: 8),
        Expanded(
          child: _Pill(
            palette: palette,
            label: _prayers[index].label,
            selected: value == _prayers[index].id,
            onTap: () => onChanged(_prayers[index].id),
          ),
        ),
      ],
    ],
  );
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.palette,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final FajrAlarmColors palette;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    curve: Curves.easeOut,
    decoration: BoxDecoration(
      color: selected ? palette.accent : palette.pillInactive,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                color: selected ? palette.onAccent : palette.text,
                fontFamily: _font,
                fontSize: 13.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CardShell extends StatelessWidget {
  const _CardShell({
    required this.palette,
    required this.title,
    required this.child,
    this.trailing,
  });

  final FajrAlarmColors palette;
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
    decoration: _cardBox(palette, color: palette.sheetCard),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              title,
              style: TextStyle(
                color: palette.text,
                fontFamily: _font,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            if (trailing != null) trailing!,
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

class _Divider extends StatelessWidget {
  const _Divider({required this.palette});

  final FajrAlarmColors palette;

  @override
  Widget build(BuildContext context) =>
      Container(height: 1, color: palette.divider);
}

class _TimingCard extends StatelessWidget {
  const _TimingCard({
    required this.palette,
    required this.minutes,
    required this.onChanged,
  });

  final FajrAlarmColors palette;
  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return _CardShell(
      palette: palette,
      title: 'التوقيت',
      child: Column(
        children: [
          _StepperRow(
            palette: palette,
            label: 'ساعات',
            value: _arabicDigits(hours),
            onMinus: hours > 0 ? () => onChanged(minutes - 60) : null,
            onPlus: hours < 12 ? () => onChanged(minutes + 60) : null,
          ),
          const SizedBox(height: 8),
          _Divider(palette: palette),
          const SizedBox(height: 8),
          _StepperRow(
            palette: palette,
            label: 'دقائق',
            value: _arabicDigits(mins),
            onMinus: minutes > 0
                ? () => onChanged((minutes - 5).clamp(0, 720).toInt())
                : null,
            onPlus: minutes < 720
                ? () => onChanged((minutes + 5).clamp(0, 720).toInt())
                : null,
          ),
        ],
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.palette,
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final FajrAlarmColors palette;
  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: Row(
      children: [
        Text(
          label,
          style: TextStyle(
            color: palette.text,
            fontFamily: _font,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              _StepButton(
                palette: palette,
                icon: Icons.remove_rounded,
                onTap: onMinus,
              ),
              SizedBox(
                width: 56,
                child: Center(
                  child: Text(
                    value,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      color: palette.text,
                      fontFamily: _font,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              _StepButton(
                palette: palette,
                icon: Icons.add_rounded,
                onTap: onPlus,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.palette,
    required this.icon,
    required this.onTap,
  });

  final FajrAlarmColors palette;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: onTap == null ? 0.35 : 1,
    child: SizedBox(
      width: 48,
      height: 48,
      child: Center(
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: palette.pillInactive,
            shape: BoxShape.circle,
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Icon(icon, size: 20, color: palette.text),
            ),
          ),
        ),
      ),
    ),
  );
}

class _WakeCard extends StatelessWidget {
  const _WakeCard({
    required this.palette,
    required this.toneLabel,
    required this.enabled,
    required this.picking,
    required this.onEnabled,
    required this.onTone,
    required this.onDelete,
  });

  final FajrAlarmColors palette;
  final String toneLabel;
  final bool enabled;
  final bool picking;
  final ValueChanged<bool> onEnabled;
  final VoidCallback? onTone;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => _CardShell(
    palette: palette,
    title: 'الاستيقاظ',
    child: Column(
      children: [
        InkWell(
          onTap: onTone,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 56,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'نغمة الرنين',
                        style: TextStyle(
                          color: palette.text,
                          fontFamily: _font,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        toneLabel,
                        style: TextStyle(
                          color: palette.muted,
                          fontFamily: _font,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (picking)
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: palette.accent,
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_left_rounded,
                    color: palette.muted,
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
        _Divider(palette: palette),
        SizedBox(
          height: 48,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'المنبّه شغال',
                  style: TextStyle(
                    color: palette.text,
                    fontFamily: _font,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _AlarmSwitch(
                palette: palette,
                value: enabled,
                onChanged: onEnabled,
              ),
            ],
          ),
        ),
        if (onDelete != null) ...[
          _Divider(palette: palette),
          InkWell(
            onTap: onDelete,
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 52,
              child: Row(
                children: [
                  Icon(
                    Icons.delete_outline_rounded,
                    color: palette.danger,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'حذف المنبّه',
                    style: TextStyle(
                      color: palette.danger,
                      fontFamily: _font,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _ToneSheet extends StatefulWidget {
  const _ToneSheet({
    required this.palette,
    required this.selected,
    required this.customTonePath,
    required this.onChanged,
    required this.onPickCustom,
  });

  final FajrAlarmColors palette;
  final String selected;
  final String? customTonePath;
  final ValueChanged<String> onChanged;
  final VoidCallback onPickCustom;

  @override
  State<_ToneSheet> createState() => _ToneSheetState();
}

class _ToneSheetState extends State<_ToneSheet> {
  static const _tones = <({String id, String label, String note})>[
    (id: 'system', label: 'نغمة المنبّه في الهاتف', note: 'الافتراضية'),
    (id: 'dawn', label: 'إشراقة الصباح', note: 'هادية'),
    (id: 'bells', label: 'جرس كلاسيكي', note: 'جرس واضح ومتكرر'),
    (id: 'pulse', label: 'نبضة منبّه متدرجة', note: 'إيقاع متصاعد للإيقاظ'),
    (id: 'adhan', label: 'الأذان', note: 'صوت الأذان'),
    (id: 'salawat', label: 'الصلاة على النبي ﷺ', note: 'صوت الصلاة على النبي'),
  ];

  late String _selected = widget.selected;
  String? _playing;
  String? _failed;
  bool _starting = false;

  @override
  void dispose() {
    // قافل الشيت = الصوت بيقف.
    FajrAlarmService.stopTonePreview();
    super.dispose();
  }

  Future<void> _preview(String toneId) async {
    if (_playing == toneId) {
      await FajrAlarmService.stopTonePreview();
      if (mounted) setState(() => _playing = null);
      return;
    }

    setState(() {
      _selected = toneId;
      _starting = true;
      _failed = null;
    });
    widget.onChanged(toneId);

    final started = await FajrAlarmService.previewTone(
      toneId: toneId,
      customTonePath: widget.customTonePath,
    );
    if (!mounted) {
      if (!started) await FajrAlarmService.stopTonePreview();
      return;
    }
    setState(() {
      _starting = false;
      _playing = started ? toneId : null;
      _failed = started ? null : toneId;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final customSelected = _selected == 'custom';
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: BoxDecoration(
          color: palette.sheet,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: EdgeInsets.fromLTRB(
          24,
          12,
          24,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.trackOff,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'نغمة الرنين',
              style: TextStyle(
                color: palette.text,
                fontFamily: _font,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            for (final tone in _tones)
              _ToneRow(
                palette: palette,
                title: tone.label,
                note: tone.note,
                selected: _selected == tone.id,
                playing: _playing == tone.id,
                busy: _starting && _selected == tone.id,
                onTap: () => _preview(tone.id),
              ),
            _Divider(palette: palette),
            _ToneRow(
              palette: palette,
              title: 'صوت من جهازك',
              note: widget.customTonePath == null
                  ? 'MP3 أو أي ملف صوتي مدعوم'
                  : 'ملفك المختار',
              selected: customSelected,
              playing: false,
              busy: false,
              onTap: widget.onPickCustom,
            ),
            const SizedBox(height: 12),
            Text(
              _failed != null
                  ? 'مش قادر أشغّل النغمة دي على الجهاز.'
                  : 'المعاينة بتشتغل بنفس صوت المنبّه.',
              style: TextStyle(
                color: _failed != null ? palette.danger : palette.muted,
                fontFamily: _font,
                fontSize: 11.5,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                if (_playing != null)
                  TextButton(
                    onPressed: () async {
                      await FajrAlarmService.stopTonePreview();
                      if (mounted) setState(() => _playing = null);
                    },
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: Text(
                      'إيقاف',
                      style: TextStyle(
                        color: palette.muted,
                        fontFamily: _font,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: Text(
                    'تم',
                    style: TextStyle(
                      color: palette.accentText,
                      fontFamily: _font,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ToneRow extends StatelessWidget {
  const _ToneRow({
    required this.palette,
    required this.title,
    required this.note,
    required this.selected,
    required this.playing,
    required this.busy,
    required this.onTap,
  });

  final FajrAlarmColors palette;
  final String title;
  final String note;
  final bool selected;
  final bool playing;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: SizedBox(
      height: 56,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: palette.text,
                    fontFamily: _font,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  note,
                  style: TextStyle(
                    color: palette.muted,
                    fontFamily: _font,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (busy)
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: palette.accent,
              ),
            )
          else if (playing)
            Icon(Icons.graphic_eq_rounded, color: palette.accent, size: 22)
          else if (selected)
            Icon(Icons.check_rounded, color: palette.accent, size: 22)
          else
            const SizedBox(width: 22),
        ],
      ),
    ),
  );
}

// ════════════════════════════════════════════════════════════════════
//  الحركة
// ════════════════════════════════════════════════════════════════════

/// بيدوّب ألوان الشاشة بين الدارك واللايت في ٢٨٠ مللي ease-in-out،
/// فمفيش قفزة ولا وميض أبيض لما وضع الجهاز يتغيّر.
class _AnimatedPalette extends StatefulWidget {
  const _AnimatedPalette({required this.builder});

  final Widget Function(BuildContext context, FajrAlarmColors palette) builder;

  @override
  State<_AnimatedPalette> createState() => _AnimatedPaletteState();
}

class _AnimatedPaletteState extends State<_AnimatedPalette>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    value: 1,
  );
  late FajrAlarmColors _from = FajrAlarmColors.of(context);
  late FajrAlarmColors _to = _from;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = FajrAlarmColors.of(context);
    if (identical(next, _to)) return;
    _from = _current;
    _to = next;
    _controller.forward(from: 0);
  }

  FajrAlarmColors get _current => FajrAlarmColors.lerp(
    _from,
    _to,
    Curves.easeInOut.transform(_controller.value),
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => widget.builder(context, _current),
  );
}

/// دخول الكروت بتتابع خفيف: كل عنصر بيبدأ بعده حوالي ٤٠ مللي.
class _Stagger extends StatelessWidget {
  const _Stagger({
    required this.index,
    required this.controller,
    required this.child,
  });

  final int index;
  final Animation<double> controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final start = (index * 0.08).clamp(0.0, 0.6).toDouble();
    final end = (start + 0.4).clamp(0.0, 1.0).toDouble();
    final animation = CurvedAnimation(
      parent: controller,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }
}
