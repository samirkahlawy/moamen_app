import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/location_allow.dart';
import 'package:moamen_app/prayer_times_service.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:moamen_app/azan_scheduler_service.dart';
import 'package:moamen_app/hijri_calendar_screen.dart';

class PrayerApp extends StatelessWidget {
  const PrayerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const PrayerTimesScreen();
  }
}

class Prayer {
  Prayer({
    required this.type,
    required this.nameAr,
    required this.time,
    required this.emoji,
    required this.alarmOn,
    this.isActive = false,
    this.isSunrise = false,
    this.statusLabel,
    this.remaining,
    this.progress,
  });

  final PrayerTimeType type;
  final String nameAr;
  final String time;
  final String emoji;
  final bool isActive;
  final bool isSunrise;
  final String? statusLabel;
  final String? remaining;
  final double? progress;
  final bool alarmOn;
}

abstract final class _AzanPalette {
  static const teal = Color(0xFF1E8B6F);
  static const tealDark = Color(0xFF0D5B47);
  static const gold = Color(0xFFCDA036);
  static Color surface(BuildContext context) =>
      AppScreenColors.background(context);
  static Color ink(BuildContext context) => AppScreenColors.text(context);
  static Color inkMuted(BuildContext context) => AppScreenColors.muted(context);
  static Color card(BuildContext context) => AppScreenColors.surface(context);
  static Color shadow(BuildContext context) => AppScreenColors.shadow(context);
}

class PrayerTimesScreen extends StatefulWidget {
  const PrayerTimesScreen({super.key});

  @override
  State<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends State<PrayerTimesScreen> {
  DailyPrayerTimes? _dailyPrayerTimes;
  bool _isLoadingPrayerTimes = true;
  final Map<PrayerTimeType, bool> _alarmState = {};
  Timer? _refreshTimer;
  AudioPlayer? _audioPlayer;
  PrayerTimeType? _lastAnnouncedPrayer;
  DateTime _selectedDate = DateTime.now();
  DailyPrayerTimes? _todayPrayerTimes;

  @override
  void initState() {
    super.initState();
    _loadAlarmPrefs();
    _loadPrayerTimes();
    _loadTodayPrayerTimes();
    _audioPlayer = AudioPlayer();
    _refreshTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _tickPrayerCountdown(),
    );
    // نطلب صلاحية المنبّه الدقيق ثم نعيد الجدولة؛ فلا يبدأ الأذان قبل الصفر.
    unawaited(
      AzanSchedulerService.requestPermissions().then(
        (_) => AzanSchedulerService.scheduleUpcomingAzans(),
      ),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _audioPlayer?.dispose();
    super.dispose();
  }

  static String _alarmPrefKey(PrayerTimeType type) => 'azan_alarm_${type.name}';

  bool _defaultAlarmEnabled(PrayerTimeType type) {
    return type != PrayerTimeType.sunrise;
  }

  bool _isAlarmEnabled(PrayerTimeType type) {
    return _alarmState[type] ?? _defaultAlarmEnabled(type);
  }

  Future<void> _loadAlarmPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    setState(() {
      for (final type in PrayerTimeType.values) {
        _alarmState[type] =
            prefs.getBool(_alarmPrefKey(type)) ?? _defaultAlarmEnabled(type);
      }
    });
  }

  Future<void> _setAlarmEnabled(PrayerTimeType type, bool enabled) async {
    setState(() => _alarmState[type] = enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_alarmPrefKey(type), enabled);
    // إعادة جدولة التنبيهات بالخلفية فوراً لتطبيق التغيير
    unawaited(AzanSchedulerService.scheduleUpcomingAzans());
  }

  String _azanAssetFor(PrayerTimeType type) {
    // Currently the app ships with a single azan file (d.mp3).
    // If you add more files later, map them per prayer type here.
    return switch (type) {
      PrayerTimeType.fajr => 'azan/d.mp3',
      PrayerTimeType.dhuhr => 'azan/d.mp3',
      PrayerTimeType.asr => 'azan/d.mp3',
      PrayerTimeType.maghrib => 'azan/d.mp3',
      PrayerTimeType.isha => 'azan/d.mp3',
      PrayerTimeType.sunrise => 'azan/d.mp3',
    };
  }

  PrayerTimeType? _prayerJustStarted(DailyPrayerTimes times, DateTime now) {
    for (final item in times.items) {
      if (item.isSunrise) continue;
      final diff = now.difference(item.time);
      if (!diff.isNegative && diff.inSeconds <= 1) {
        return item.type;
      }
    }
    return null;
  }

  Future<void> _loadPrayerTimes() async {
    final prayerTimes = await PrayerTimesService.loadToday(now: _selectedDate);
    if (!mounted) return;

    setState(() {
      _dailyPrayerTimes = prayerTimes;
      _isLoadingPrayerTimes = false;
    });
  }

  void _tickPrayerCountdown() {
    final currentPrayerTimes = _dailyPrayerTimes;
    final todayTimes = _todayPrayerTimes;
    if (!mounted || (currentPrayerTimes == null && todayTimes == null)) return;

    final now = DateTime.now();

    // Update today's prayer times and run azan triggers based on today.
    if (todayTimes != null) {
      // نفس القيم بالظبط، بس من غير إعادة حساب مواقيت اليوم كل ثانية.
      final updatedToday = PrayerTimesService.refresh(todayTimes, now: now);

      // If user is viewing today, also update the main visible prayerTimes.
      final todayOnly = DateTime(now.year, now.month, now.day);
      final selectedOnly = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
      );
      final isViewingToday = selectedOnly == todayOnly;

      setState(() {
        _todayPrayerTimes = updatedToday;
        if (isViewingToday) {
          _dailyPrayerTimes = updatedToday;
        }
      });

      try {
        final startedType = _prayerJustStarted(updatedToday, now);
        if (startedType != null &&
            _lastAnnouncedPrayer != startedType &&
            _isAlarmEnabled(startedType)) {
          _lastAnnouncedPrayer = startedType;
          final player = _audioPlayer;
          if (player != null) {
            unawaited(player.stop());
            unawaited(player.play(AssetSource(_azanAssetFor(startedType))));
          }
        }
      } catch (_) {}
    }
  }

  Future<void> _openLocationScreen() async {
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(builder: (context) => const LocationAllowScreen()),
    );
    await _loadPrayerTimes();
    await _loadTodayPrayerTimes();
  }

  Future<void> _loadTodayPrayerTimes() async {
    final today = DateTime.now();
    final prayerTimes = await PrayerTimesService.loadToday(now: today);
    if (!mounted) return;

    setState(() {
      _todayPrayerTimes = prayerTimes;
    });
  }

  List<Prayer> _buildPrayerCards(DailyPrayerTimes prayerTimes) {
    final now = DateTime.now();
    final todayOnly = DateTime(now.year, now.month, now.day);
    final selectedOnly = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    final isPastDay = selectedOnly.isBefore(todayOnly);

    return prayerTimes.items.map((item) {
      final isNext = item.time.isAtSameMomentAs(prayerTimes.nextPrayer.time);
      final hasPassed = isPastDay || item.time.isBefore(now);
      final alarmOn = isPastDay
          ? false
          : _alarmState.putIfAbsent(item.type, () => !item.isSunrise);

      return Prayer(
        type: item.type,
        nameAr: item.nameAr,
        time: PrayerTimesService.formatTime(item.time),
        emoji: item.emoji,
        isActive: isNext,
        isSunrise: item.isSunrise,
        statusLabel: isNext ? 'القادمة' : (hasPassed ? 'انتهت' : 'قادمة'),
        remaining: isNext
            ? PrayerTimesService.formatDurationClock(
                prayerTimes.remainingToNext,
              )
            : null,
        progress: isNext ? prayerTimes.progressToNext : null,
        alarmOn: alarmOn,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _AzanPalette.surface(context),
        body: _buildBody(),
      ),
    );
  }

  bool _canChangeSelectedDate(int deltaDays) {
    final base = DateTime.now();
    final today = DateTime(base.year, base.month, base.day);
    final minDate = today.subtract(const Duration(days: 10));
    final maxDate = today.add(const Duration(days: 15));
    final candidate = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    ).add(Duration(days: deltaDays));

    return !candidate.isBefore(minDate) && !candidate.isAfter(maxDate);
  }

  Future<void> _changeSelectedDateBy(int days) async {
    if (!_canChangeSelectedDate(days)) return;
    setState(() {
      _selectedDate = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
      ).add(Duration(days: days));
      _isLoadingPrayerTimes = true;
    });
    await _loadPrayerTimes();
  }

  Widget _buildBody() {
    if (_isLoadingPrayerTimes) {
      return _LoadingView(onBack: _popIfPossible);
    }

    final prayerTimes = _dailyPrayerTimes;
    if (prayerTimes == null) {
      return _MissingLocationView(
        onBack: _popIfPossible,
        onSetLocation: _openLocationScreen,
      );
    }

    final prayers = _buildPrayerCards(prayerTimes);

    return RefreshIndicator(
      color: _AzanPalette.teal,
      backgroundColor: _AzanPalette.card(context),
      onRefresh: _loadPrayerTimes,
      edgeOffset: MediaQuery.paddingOf(context).top + 8,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: _HeaderSection(
              prayerTimes: prayerTimes,
              onBack: _popIfPossible,
              onSettings: _openLocationScreen,
              onPrevDate: () => _changeSelectedDateBy(-1),
              onNextDate: () => _changeSelectedDateBy(1),
              prevEnabled: _canChangeSelectedDate(-1),
              nextEnabled: _canChangeSelectedDate(1),
              selectedDate: _selectedDate,
            ),
          ),
          SliverToBoxAdapter(
            child:
                _NextPrayerHero(
                      prayerTimes:
                          (_selectedDate.year == DateTime.now().year &&
                              _selectedDate.month == DateTime.now().month &&
                              _selectedDate.day == DateTime.now().day)
                          ? prayerTimes
                          : (_todayPrayerTimes ?? prayerTimes),
                    )
                    .animate()
                    .fadeIn(duration: 420.ms, curve: Curves.easeOut)
                    .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14, top: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 18,
                          decoration: BoxDecoration(
                            color: _AzanPalette.gold,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'جدول اليوم',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: _AzanPalette.ink(context),
                            letterSpacing: -0.2,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${prayers.length} مواقيت',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _AzanPalette.ink(
                              context,
                            ).withValues(alpha: 0.45),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final prayer = prayers[index - 1];
                return _PrayerCard(
                      prayer: prayer,
                      onAlarmChanged: (value) {
                        final now = DateTime.now();
                        final todayOnly = DateTime(
                          now.year,
                          now.month,
                          now.day,
                        );
                        final selectedOnly = DateTime(
                          _selectedDate.year,
                          _selectedDate.month,
                          _selectedDate.day,
                        );
                        if (selectedOnly.isBefore(todayOnly)) {
                          return; // ignore changes for past-date views
                        }
                        _setAlarmEnabled(prayer.type, value);
                      },
                    )
                    .animate()
                    .fadeIn(
                      duration: 380.ms,
                      delay: (60 * index).ms,
                      curve: Curves.easeOut,
                    )
                    .slideX(
                      begin: 0.04,
                      end: 0,
                      duration: 380.ms,
                      delay: (60 * index).ms,
                      curve: Curves.easeOutCubic,
                    );
              }, childCount: prayers.length + 1),
            ),
          ),
        ],
      ),
    );
  }

  void _popIfPossible() {
    if (Navigator.canPop(context)) {
      Navigator.of(context).pop();
    }
  }
}

class _HeaderSection extends StatelessWidget {
  const _HeaderSection({
    required this.prayerTimes,
    required this.onBack,
    required this.onSettings,
    required this.onPrevDate,
    required this.onNextDate,
    required this.prevEnabled,
    required this.nextEnabled,
    required this.selectedDate,
  });

  final DailyPrayerTimes prayerTimes;
  final VoidCallback onBack;
  final VoidCallback onSettings;
  final VoidCallback onPrevDate;
  final VoidCallback onNextDate;
  final bool prevEnabled;
  final bool nextEnabled;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context) {
    final date = prayerTimes.date;
    final topPadding = MediaQuery.paddingOf(context).top;

    return Container(
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(36),
          bottomRight: Radius.circular(36),
        ),
        gradient: LinearGradient(
          colors: [_AzanPalette.teal, _AzanPalette.tealDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -40,
            left: -30,
            child: _DecorCircle(
              size: 140,
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          Positioned(
            top: 60,
            right: -20,
            child: _DecorCircle(
              size: 90,
              color: _AzanPalette.gold.withValues(alpha: 0.12),
            ),
          ),
          Positioned(
            bottom: 30,
            left: 40,
            child: _DecorCircle(
              size: 56,
              color: Colors.white.withValues(alpha: 0.05),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(12, topPadding + 4, 12, 28),
            child: Column(
              children: [
                Row(
                  children: [
                    _HeaderIconButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onPressed: onBack,
                    ),
                    const Expanded(
                      child: Column(
                        children: [
                          Text(
                            'مواقيت الصلاة',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -0.3,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'أوقات دقيقة حسب موقعك',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xBFFFFFFF),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _HeaderIconButton(
                      icon: Icons.location_on_outlined,
                      onPressed: onSettings,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _GlassChip(
                  icon: Icons.place_outlined,
                  label: prayerTimes.location.displayAddress,
                ),
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              PrayerTimesService.weekdayName(date),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.75),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              PrayerTimesService.gregorianDateText(date),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.15,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 42,
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context, rootNavigator: true).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const HijriCalendarScreen(),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'التاريخ الهجري',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white.withValues(
                                        alpha: 0.75,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    PrayerTimesService.hijriDateText(date),
                                    textAlign: TextAlign.end,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      height: 1.25,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _NavigationButton(
                      enabled: prevEnabled,
                      onPressed: onPrevDate,
                      icon: Icons.arrow_back_ios_new_rounded,
                    ),
                    const SizedBox(width: 24),
                    _NavigationButton(
                      enabled: nextEnabled,
                      onPressed: onNextDate,
                      icon: Icons.arrow_forward_ios_rounded,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NextPrayerHero extends StatelessWidget {
  const _NextPrayerHero({required this.prayerTimes});

  final DailyPrayerTimes prayerTimes;

  @override
  Widget build(BuildContext context) {
    final next = prayerTimes.nextPrayer;
    final countdown = PrayerTimesService.formatDurationClock(
      prayerTimes.remainingToNext,
    );
    final parts = countdown.split(':');
    final progress = prayerTimes.progressToNext;

    return Transform.translate(
      offset: const Offset(0, -18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _AzanPalette.card(context),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(28),
              bottomRight: Radius.circular(28),
            ),
            border: Border.all(
              color: _AzanPalette.teal.withValues(alpha: 0.12),
            ),
            boxShadow: [
              BoxShadow(
                color: _AzanPalette.teal.withValues(alpha: 0.14),
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: _AzanPalette.shadow(context),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  _PrayerIconBadge(type: next.type, size: 52, iconSize: 26),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _AzanPalette.teal.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'الصلاة القادمة',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _AzanPalette.teal,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          next.nameAr,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: _AzanPalette.ink(context),
                            letterSpacing: -0.4,
                          ),
                        ),
                        Text(
                          'الأذان ${PrayerTimesService.formatTime(next.time)}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _AzanPalette.inkMuted(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 72,
                          height: 72,
                          child: CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 5,
                            backgroundColor: _AzanPalette.teal.withValues(
                              alpha: 0.12,
                            ),
                            valueColor: const AlwaysStoppedAnimation(
                              _AzanPalette.teal,
                            ),
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Text(
                          '${(progress * 100).round()}%',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: _AzanPalette.teal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _AzanPalette.teal.withValues(alpha: 0.08),
                      _AzanPalette.gold.withValues(alpha: 0.08),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _CountdownDigit(value: parts[0]),
                    _CountdownSeparator(),
                    _CountdownDigit(value: parts[1]),
                    _CountdownSeparator(),
                    _CountdownDigit(value: parts[2]),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                PrayerTimesService.formatDurationShort(
                  prayerTimes.remainingToNext,
                ),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _AzanPalette.ink(context).withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrayerCard extends StatelessWidget {
  const _PrayerCard({required this.prayer, required this.onAlarmChanged});

  final Prayer prayer;
  final ValueChanged<bool> onAlarmChanged;

  bool get _isPassed => prayer.statusLabel == 'انتهت';

  @override
  Widget build(BuildContext context) {
    if (prayer.isActive) {
      return _ActivePrayerCard(prayer: prayer, onAlarmChanged: onAlarmChanged);
    }

    return Opacity(
      opacity: _isPassed ? 0.62 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(14, 14, 16, 12),
        decoration: BoxDecoration(
          color: _AzanPalette.card(context),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: _isPassed
                ? Colors.transparent
                : _AzanPalette.teal.withValues(alpha: 0.06),
          ),
          boxShadow: [
            BoxShadow(
              color: _AzanPalette.shadow(context),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                _PrayerIconBadge(type: prayer.type, size: 46, iconSize: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            prayer.nameAr,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: _AzanPalette.ink(context),
                            ),
                          ),
                          if (prayer.statusLabel != null) ...[
                            const SizedBox(width: 8),
                            _StatusPill(label: prayer.statusLabel!),
                          ],
                        ],
                      ),
                      if (prayer.isSunrise)
                        Text(
                          'وقت الشروق',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: _AzanPalette.inkMuted(context),
                          ),
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      prayer.time,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: _AzanPalette.ink(context),
                        letterSpacing: -0.5,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      'م',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _AzanPalette.inkMuted(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (!prayer.isSunrise) ...[
              const SizedBox(height: 12),
              Divider(
                height: 1,
                color: _AzanPalette.ink(context).withValues(alpha: 0.06),
              ),
              const SizedBox(height: 10),
              _AlarmToggle(
                value: prayer.alarmOn,
                onChanged: onAlarmChanged,
                activeColor: _AzanPalette.teal,
                muted: _isPassed,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActivePrayerCard extends StatelessWidget {
  const _ActivePrayerCard({required this.prayer, required this.onAlarmChanged});

  final Prayer prayer;
  final ValueChanged<bool> onAlarmChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [_AzanPalette.teal, _AzanPalette.tealDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _AzanPalette.teal.withValues(alpha: 0.38),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -20,
            left: -10,
            child: _DecorCircle(
              size: 80,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _AzanPalette.gold.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'الآن',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: _AzanPalette.ink(context),
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      prayer.time,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -0.6,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      prayer.nameAr,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    if (prayer.remaining != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 15,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            prayer.remaining!,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.9),
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: prayer.progress ?? 0,
                    minHeight: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.22),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFF3E5AB)),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'الوقت المتبقي',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.75),
                      ),
                    ),
                    Text(
                      '${((prayer.progress ?? 0) * 100).round()}%',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
                if (!prayer.isSunrise) ...[
                  const SizedBox(height: 12),
                  _AlarmToggle(
                    value: prayer.alarmOn,
                    onChanged: onAlarmChanged,
                    activeColor: Colors.white,
                    muted: false,
                    onDark: true,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerIconBadge extends StatelessWidget {
  const _PrayerIconBadge({
    required this.type,
    required this.size,
    required this.iconSize,
  });

  final PrayerTimeType type;
  final double size;
  final double iconSize;

  static (IconData icon, Color bg, Color fg) _style(PrayerTimeType type) {
    return switch (type) {
      PrayerTimeType.fajr => (
        Icons.wb_twilight_rounded,
        const Color(0xFFE8EAF6),
        const Color(0xFF3949AB),
      ),
      PrayerTimeType.sunrise => (
        Icons.wb_sunny_rounded,
        const Color(0xFFFFF3E0),
        const Color(0xFFEF6C00),
      ),
      PrayerTimeType.dhuhr => (
        Icons.light_mode_rounded,
        const Color(0xFFFFF8E1),
        const Color(0xFFF9A825),
      ),
      PrayerTimeType.asr => (
        Icons.wb_cloudy_rounded,
        const Color(0xFFE3F2FD),
        const Color(0xFF1565C0),
      ),
      PrayerTimeType.maghrib => (
        Icons.wb_twilight_rounded,
        const Color(0xFFFBE9E7),
        const Color(0xFFD84315),
      ),
      PrayerTimeType.isha => (
        Icons.nights_stay_rounded,
        const Color(0xFFEDE7F6),
        const Color(0xFF5E35B1),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (icon, bg, fg) = _style(type);
    final isDark = AppScreenColors.isDark(context);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isDark ? bg.withValues(alpha: 0.22) : bg,
        borderRadius: BorderRadius.circular(size * 0.32),
        border: isDark ? Border.all(color: fg.withValues(alpha: 0.18)) : null,
      ),
      child: Icon(icon, color: fg, size: iconSize),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final isNext = label == 'القادمة';
    final isDone = label == 'انتهت';

    final Color bg;
    final Color fg;

    if (isNext) {
      bg = _AzanPalette.teal.withValues(alpha: 0.12);
      fg = _AzanPalette.teal;
    } else if (isDone) {
      bg = _AzanPalette.ink(context).withValues(alpha: 0.06);
      fg = _AzanPalette.inkMuted(context);
    } else {
      bg = _AzanPalette.gold.withValues(alpha: 0.15);
      fg = const Color(0xFF8A6D1A);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _AlarmToggle extends StatelessWidget {
  const _AlarmToggle({
    required this.value,
    required this.onChanged,
    required this.activeColor,
    required this.muted,
    this.onDark = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;
  final bool muted;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final labelColor = onDark
        ? Colors.white.withValues(alpha: muted ? 0.5 : 0.85)
        : _AzanPalette.inkMuted(context).withValues(alpha: muted ? 0.6 : 1);

    return Row(
      children: [
        Icon(
          value
              ? Icons.notifications_active_rounded
              : Icons.notifications_none_rounded,
          size: 18,
          color: labelColor,
        ),
        const SizedBox(width: 8),
        Text(
          'تنبيه الأذان',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: labelColor,
          ),
        ),
        const Spacer(),
        GestureDetector(
          onTap: muted ? null : () => onChanged(!value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 48,
            height: 28,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: value
                  ? (onDark
                        ? Colors.white.withValues(alpha: 0.35)
                        : activeColor.withValues(alpha: 0.85))
                  : (onDark
                        ? Colors.white.withValues(alpha: 0.15)
                        : _AzanPalette.ink(context).withValues(alpha: 0.08)),
            ),
            child: Align(
              alignment: value ? Alignment.centerLeft : Alignment.centerRight,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: onDark ? Colors.white : Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value ? 'مفعّل' : 'مغلق',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: labelColor,
          ),
        ),
      ],
    );
  }
}

class _CountdownDigit extends StatelessWidget {
  const _CountdownDigit({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: _AzanPalette.card(context),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: _AzanPalette.teal.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        value,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w900,
          color: _AzanPalette.ink(context),
          fontFeatures: [FontFeature.tabularFigures()],
          letterSpacing: -0.5,
        ),
      ),
    );
  }
}

class _CountdownSeparator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        ':',
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: _AzanPalette.teal,
        ),
      ),
    );
  }
}

class _NavigationButton extends StatelessWidget {
  const _NavigationButton({
    required this.enabled,
    required this.onPressed,
    required this.icon,
  });

  final bool enabled;
  final VoidCallback onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onPressed : null,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: enabled
                ? (isDark
                      ? LinearGradient(
                          colors: [
                            _AzanPalette.card(context),
                            AppScreenColors.surfaceAlt(context),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : const LinearGradient(
                          colors: [Colors.white, Color(0xFFFAFAFA)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ))
                : null,
            color: enabled
                ? null
                : _AzanPalette.card(context).withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: enabled
                  ? _AzanPalette.gold.withValues(alpha: 0.3)
                  : Colors.transparent,
              width: 1.5,
            ),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: _AzanPalette.teal.withValues(alpha: 0.18),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                    if (!isDark)
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.6),
                        blurRadius: 6,
                        offset: const Offset(0, -1),
                      ),
                  ]
                : [],
          ),
          child: Icon(
            icon,
            size: 24,
            color: enabled
                ? _AzanPalette.ink(context)
                : _AzanPalette.ink(context).withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 16),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}

class _DecorCircle extends StatelessWidget {
  const _DecorCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 220 + MediaQuery.paddingOf(context).top,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_AzanPalette.teal, _AzanPalette.tealDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(36),
              bottomRight: Radius.circular(36),
            ),
          ),
          child: SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: _HeaderIconButton(
                  icon: Icons.arrow_forward_ios_rounded,
                  onPressed: onBack,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    color: _AzanPalette.teal,
                    strokeWidth: 3,
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'جاري حساب المواقيت...',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _AzanPalette.inkMuted(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MissingLocationView extends StatelessWidget {
  const _MissingLocationView({
    required this.onBack,
    required this.onSetLocation,
  });

  final VoidCallback onBack;
  final VoidCallback onSetLocation;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            height: 180 + MediaQuery.paddingOf(context).top,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_AzanPalette.teal, _AzanPalette.tealDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(36),
                bottomRight: Radius.circular(36),
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    _HeaderIconButton(
                      icon: Icons.arrow_forward_ios_rounded,
                      onPressed: onBack,
                    ),
                    const Expanded(
                      child: Text(
                        'مواقيت الصلاة',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 42),
                  ],
                ),
              ),
            ),
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: _AzanPalette.teal.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.location_searching_rounded,
                    size: 42,
                    color: _AzanPalette.teal,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'حدد موقعك لعرض المواقيت',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _AzanPalette.ink(context),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'نحسب الأوقات بدقة حسب مدينتك ونحفظ الموقع لمرة واحدة.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                    color: _AzanPalette.inkMuted(context),
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: onSetLocation,
                    icon: const Icon(Icons.my_location_rounded, size: 20),
                    label: const Text(
                      'تحديد الموقع',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: _AzanPalette.teal,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
