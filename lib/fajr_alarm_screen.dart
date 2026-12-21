import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/azan_scheduler_service.dart';
import 'package:moamen_app/fajr_alarm_service.dart';

class FajrAlarmScreen extends StatefulWidget {
  const FajrAlarmScreen({super.key});

  @override
  State<FajrAlarmScreen> createState() => _FajrAlarmScreenState();
}

class _FajrAlarmScreenState extends State<FajrAlarmScreen> {
  List<FajrAlarm> _alarms = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final alarms = await FajrAlarmService.loadAlarms();
    if (mounted) {
      setState(() {
        _alarms = alarms;
        _loading = false;
      });
    }
  }

  Future<void> _save(List<FajrAlarm> alarms) async {
    setState(() => _alarms = alarms);
    await AzanSchedulerService.requestPermissions();
    await FajrAlarmService.saveAlarms(alarms);
  }

  Future<void> _openEditor([FajrAlarm? existing]) async {
    final result = await showModalBottomSheet<FajrAlarm>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FajrAlarmEditor(alarm: existing),
    );
    if (result == null) return;
    final next = [..._alarms];
    final index = next.indexWhere((alarm) => alarm.id == result.id);
    if (index == -1) {
      next.add(result);
    } else {
      next[index] = result;
    }
    await _save(next);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppThemeColors.background(isDark),
        appBar: AppBar(
          title: const Text(
            'منبّه الفجر',
            style: TextStyle(
              fontFamily: 'NotoSansArabic',
              fontWeight: FontWeight.w600,
            ),
          ),
          centerTitle: true,
        ),
        floatingActionButton: _alarms.length >= FajrAlarmService.maxAlarms
            ? null
            : FloatingActionButton.extended(
                onPressed: () => _openEditor(),
                backgroundColor: AppThemeColors.emerald,
                icon: const Icon(Icons.add_alarm_rounded),
                label: const Text(
                  'إضافة منبّه',
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
                children: [
                  _IntroCard(count: _alarms.length),
                  const SizedBox(height: 22),
                  if (_alarms.isEmpty)
                    const _EmptyAlarms()
                  else ...[
                    Text(
                      'منبّهاتك',
                      style: TextStyle(
                        color: AppThemeColors.text(isDark),
                        fontFamily: 'NotoSansArabic',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final alarm in _alarms)
                      _AlarmCard(
                        alarm: alarm,
                        onToggle: (value) => _save(
                          _alarms
                              .map(
                                (item) => item.id == alarm.id
                                    ? item.copyWith(enabled: value)
                                    : item,
                              )
                              .toList(),
                        ),
                        onEdit: () => _openEditor(alarm),
                        onDelete: () => _save(
                          _alarms.where((item) => item.id != alarm.id).toList(),
                        ),
                      ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.count});
  final int count;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF195E4F), Color(0xFF278B70)],
      ),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .14),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.nightlight_round,
            color: Color(0xFFFFE9A7),
            size: 28,
          ),
        ),
        const SizedBox(width: 14),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'استيقظ قبل الفجر براحة',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'NotoSansArabic',
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'حدّد الوقت والنغمة التي تناسبك',
                style: TextStyle(
                  color: Colors.white70,
                  fontFamily: 'NotoSansArabic',
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Text(
          '$count/7',
          style: const TextStyle(
            color: Color(0xFFFFE9A7),
            fontFamily: 'NotoSansArabic',
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _EmptyAlarms extends StatelessWidget {
  const _EmptyAlarms();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 54),
    child: Column(
      children: [
        Icon(
          Icons.alarm_add_rounded,
          color: AppThemeColors.emerald.withValues(alpha: .65),
          size: 54,
        ),
        const SizedBox(height: 16),
        Text(
          'لم تضف أي منبّه بعد',
          style: TextStyle(
            color: AppScreenColors.text(context),
            fontFamily: 'NotoSansArabic',
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'أنشئ منبّهًا واحدًا أو أكثر قبل أذان الفجر.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppScreenColors.muted(context),
            fontFamily: 'NotoSansArabic',
          ),
        ),
      ],
    ),
  );
}

class _AlarmCard extends StatelessWidget {
  const _AlarmCard({
    required this.alarm,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });
  final FajrAlarm alarm;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 12),
    color: AppScreenColors.surface(context),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: AppScreenColors.border(context)),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppThemeColors.emerald.withValues(alpha: .12),
              ),
              child: const Icon(
                Icons.alarm_rounded,
                color: AppThemeColors.emerald,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    alarm.offsetLabel,
                    style: TextStyle(
                      color: AppScreenColors.text(context),
                      fontFamily: 'NotoSansArabic',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'يتكرر يوميًا • ${alarm.toneLabel}',
                    style: TextStyle(
                      color: AppScreenColors.muted(context),
                      fontFamily: 'NotoSansArabic',
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Switch.adaptive(
                  value: alarm.enabled,
                  activeTrackColor: AppThemeColors.emerald,
                  onChanged: onToggle,
                ),
                InkWell(
                  onTap: onDelete,
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.red.shade400,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _FajrAlarmEditor extends StatefulWidget {
  const _FajrAlarmEditor({this.alarm});
  final FajrAlarm? alarm;
  @override
  State<_FajrAlarmEditor> createState() => _FajrAlarmEditorState();
}

class _FajrAlarmEditorState extends State<_FajrAlarmEditor> {
  late int _minutes = widget.alarm?.minutesBefore ?? 20;
  late String _toneId = widget.alarm?.toneId ?? 'system';
  late String _prayerType = widget.alarm?.prayerType ?? 'fajr';
  String? _customTonePath;
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    _customTonePath = widget.alarm?.customTonePath;
  }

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

  InputDecoration _timeFieldDecoration(BuildContext context) => InputDecoration(
    filled: true,
    fillColor: AppScreenColors.background(context),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    ),
  );

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: SafeArea(
      child: Container(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 22,
        ),
        decoration: BoxDecoration(
          color: AppScreenColors.surface(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppScreenColors.border(context),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                widget.alarm == null ? 'منبّه فجر جديد' : 'تعديل المنبّه',
                style: TextStyle(
                  color: AppScreenColors.text(context),
                  fontFamily: 'NotoSansArabic',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'سيعمل يوميًا قبل أذان الفجر.',
                style: TextStyle(
                  color: AppScreenColors.muted(context),
                  fontFamily: 'NotoSansArabic',
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'المنبّه قبل صلاة',
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _prayerType,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppScreenColors.background(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: const [
                  DropdownMenuItem(value: 'fajr', child: Text('الفجر')),
                  DropdownMenuItem(value: 'dhuhr', child: Text('الظهر')),
                  DropdownMenuItem(value: 'asr', child: Text('العصر')),
                  DropdownMenuItem(value: 'maghrib', child: Text('المغرب')),
                  DropdownMenuItem(value: 'isha', child: Text('العشاء')),
                ],
                onChanged: (value) =>
                    setState(() => _prayerType = value ?? 'fajr'),
              ),
              const SizedBox(height: 22),
              const Text(
                'الوقت قبل الصلاة',
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _minutes ~/ 60,
                      decoration: _timeFieldDecoration(context),
                      items: List.generate(13, (index) => index)
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text('$value ساعة'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() {
                        _minutes = (value ?? 0) * 60 + (_minutes % 60);
                      }),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: _minutes % 60,
                      decoration: _timeFieldDecoration(context),
                      items: List.generate(60, (index) => index)
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text('$value دقيقة'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) => setState(() {
                        _minutes = (_minutes ~/ 60) * 60 + (value ?? 0);
                      }),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const Text(
                'نغمة المنبّه',
                style: TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              RadioGroup<String>(
                groupValue: _toneId,
                onChanged: (value) => setState(() => _toneId = value!),
                child: Column(
                  children: [
                    for (final tone in const [
                      ('system', 'نغمة المنبّه في الهاتف'),
                      ('dawn', 'إشراقة الصباح'),
                      ('bells', 'أجراس هادئة'),
                      ('pulse', 'نبضة منبّه متدرجة'),
                    ])
                      RadioListTile<String>(
                        contentPadding: EdgeInsets.zero,
                        value: tone.$1,
                        activeColor: AppThemeColors.emerald,
                        title: Text(
                          tone.$2,
                          style: const TextStyle(fontFamily: 'NotoSansArabic'),
                        ),
                      ),
                  ],
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.audio_file_rounded,
                  color: AppThemeColors.emerald,
                ),
                title: Text(
                  _toneId == 'custom' ? 'صوتك المختار' : 'اختر صوتًا من جهازك',
                  style: const TextStyle(fontFamily: 'NotoSansArabic'),
                ),
                subtitle: const Text(
                  'MP3 أو أي ملف صوتي مدعوم',
                  style: TextStyle(fontFamily: 'NotoSansArabic', fontSize: 11),
                ),
                trailing: _picking
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.chevron_left_rounded),
                onTap: _picking ? null : _pickTone,
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppThemeColors.emerald,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () => Navigator.pop(
                    context,
                    FajrAlarm(
                      id:
                          widget.alarm?.id ??
                          DateTime.now().microsecondsSinceEpoch.toString(),
                      minutesBefore: _minutes,
                      toneId: _toneId,
                      prayerType: _prayerType,
                      customTonePath: _customTonePath,
                      enabled: widget.alarm?.enabled ?? true,
                    ),
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text(
                    'حفظ المنبّه',
                    style: TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
