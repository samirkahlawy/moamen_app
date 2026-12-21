import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/azan_scheduler_service.dart';
import 'package:moamen_app/azan_sound_service.dart';
import 'package:moamen_app/hijri_calendar_screen.dart';
import 'package:moamen_app/location_allow.dart';
import 'package:moamen_app/prayer_sky_theme.dart';
import 'package:moamen_app/prayer_times_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    required this.periodSuffix,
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
  final String periodSuffix;
  final String emoji;
  final bool isActive;
  final bool isSunrise;
  final String? statusLabel;
  final String? remaining;
  final double? progress;
  final bool alarmOn;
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
  CustomAzanInfo? _customAzan;
  DateTime _selectedDate = DateTime.now();
  DailyPrayerTimes? _todayPrayerTimes;

  @override
  void initState() {
    super.initState();
    _loadAlarmPrefs();
    _loadCustomAzan();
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

  Future<void> _loadCustomAzan() async {
    final customAzan = await AzanSoundService.getCustomAzan();
    if (mounted) setState(() => _customAzan = customAzan);
  }

  Future<void> _setAlarmEnabled(PrayerTimeType type, bool enabled) async {
    setState(() => _alarmState[type] = enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_alarmPrefKey(type), enabled);
    // إعادة جدولة التنبيهات بالخلفية فوراً لتطبيق التغيير
    unawaited(AzanSchedulerService.scheduleUpcomingAzans());
  }

  String _azanAssetFor(PrayerTimeType type) {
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

    if (todayTimes != null) {
      final updatedToday = PrayerTimesService.refresh(todayTimes, now: now);
      final isViewingToday = _isSameDay(_selectedDate, now);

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
          // The Android receiver owns custom playback, including while the app
          // is open. This avoids playing the bundled sound alongside it.
          final player = _audioPlayer;
          if (player != null && _customAzan == null) {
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

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<Prayer> _buildPrayerCards(DailyPrayerTimes prayerTimes) {
    final now = DateTime.now();
    final todayOnly = DateTime(now.year, now.month, now.day);
    final selectedOnly = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    final isPastDay = selectedOnly.isBefore(todayOnly);
    final isFutureDay = selectedOnly.isAfter(todayOnly);

    return prayerTimes.items.map((item) {
      final isNext =
          !isPastDay &&
          !isFutureDay &&
          item.time.isAtSameMomentAs(prayerTimes.nextPrayer.time);
      final hasPassed = isPastDay || (!isFutureDay && item.time.isBefore(now));
      final alarmOn = isPastDay
          ? false
          : _alarmState.putIfAbsent(item.type, () => !item.isSunrise);

      return Prayer(
        type: item.type,
        nameAr: item.nameAr,
        time: PrayerTimesService.formatTime(item.time),
        periodSuffix: item.time.hour < 12 ? 'ص' : 'م',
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
    final appIsDark = AppScreenColors.isDark(context);
    final skyTheme = PrayerSkyTheme.forPrayerTimes(
      _todayPrayerTimes ?? _dailyPrayerTimes,
    );
    final scaffoldBg = appIsDark
        ? AppThemeColors.darkBackground
        : skyTheme.pageBackground;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: scaffoldBg,
          body: _buildBody(skyTheme, appIsDark),
        ),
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

  Future<void> _jumpToToday() async {
    final now = DateTime.now();
    if (_isSameDay(_selectedDate, now)) return;
    setState(() {
      _selectedDate = now;
      _isLoadingPrayerTimes = true;
    });
    await _loadPrayerTimes();
  }

  Widget _buildBody(PrayerSkyTheme skyTheme, bool appIsDark) {
    if (_isLoadingPrayerTimes) {
      return _LoadingView(skyTheme: skyTheme, onBack: _popIfPossible);
    }

    final prayerTimes = _dailyPrayerTimes;
    if (prayerTimes == null) {
      return _MissingLocationView(
        skyTheme: skyTheme,
        onBack: _popIfPossible,
        onSetLocation: _openLocationScreen,
      );
    }

    final prayers = _buildPrayerCards(prayerTimes);
    final isViewingToday = _isSameDay(_selectedDate, DateTime.now());
    final heroTimes = isViewingToday
        ? prayerTimes
        : (_todayPrayerTimes ?? prayerTimes);

    return RefreshIndicator(
      color: skyTheme.accentColor,
      backgroundColor: AppScreenColors.surface(context),
      onRefresh: () async {
        await _loadPrayerTimes();
        await _loadTodayPrayerTimes();
      },
      edgeOffset: MediaQuery.paddingOf(context).top + 12,
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: _AtmosphericHeader(
              skyTheme: skyTheme,
              prayerTimes: heroTimes,
              locationAddress: prayerTimes.location.displayAddress,
              onBack: _popIfPossible,
              onLocationTap: _openLocationScreen,
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: _DateNavigatorCard(
                date: prayerTimes.date,
                skyTheme: skyTheme,
                isViewingToday: isViewingToday,
                prevEnabled: _canChangeSelectedDate(-1),
                nextEnabled: _canChangeSelectedDate(1),
                onPrevDate: () => _changeSelectedDateBy(-1),
                onNextDate: () => _changeSelectedDateBy(1),
                onJumpToday: _jumpToToday,
                onHijriTap: () {
                  Navigator.of(context, rootNavigator: true).push(
                    MaterialPageRoute(
                      builder: (context) => const HijriCalendarScreen(),
                    ),
                  );
                },
              ),
            ).animate().fadeIn(duration: 320.ms).slideY(begin: 0.05, end: 0),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              18,
              12,
              18,
              MediaQuery.paddingOf(context).bottom + 28,
            ),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14, top: 2),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 18,
                          decoration: BoxDecoration(
                            color: skyTheme.accentColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          isViewingToday ? 'جدول اليوم' : 'مواقيت اليوم المختار',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppScreenColors.text(context),
                            letterSpacing: -0.2,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: skyTheme.primaryHeaderColor.withValues(
                              alpha: appIsDark ? 0.28 : 0.08,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${prayers.length} مواقيت',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: appIsDark
                                  ? skyTheme.accentColor
                                  : skyTheme.primaryHeaderColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final prayer = prayers[index - 1];
                return _PrayerScheduleCard(
                      prayer: prayer,
                      skyTheme: skyTheme,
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
                        if (selectedOnly.isBefore(todayOnly)) return;
                        _setAlarmEnabled(prayer.type, value);
                      },
                    )
                    .animate()
                    .fadeIn(
                      duration: 320.ms,
                      delay: (45 * index).ms,
                      curve: Curves.easeOut,
                    )
                    .slideY(
                      begin: 0.06,
                      end: 0,
                      duration: 320.ms,
                      delay: (45 * index).ms,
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

class _AtmosphericHeader extends StatelessWidget {
  const _AtmosphericHeader({
    required this.skyTheme,
    required this.prayerTimes,
    required this.locationAddress,
    required this.onBack,
    required this.onLocationTap,
  });

  final PrayerSkyTheme skyTheme;
  final DailyPrayerTimes prayerTimes;
  final String locationAddress;
  final VoidCallback onBack;
  final VoidCallback onLocationTap;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final next = prayerTimes.nextPrayer;
    final countdown = PrayerTimesService.formatDurationClock(
      prayerTimes.remainingToNext,
    );
    final parts = countdown.split(':');
    final progress = prayerTimes.progressToNext;
    final nextPeriod = next.time.hour < 12 ? 'ص' : 'م';

    return ClipRRect(
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(36),
        bottomRight: Radius.circular(36),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: skyTheme.gradientColors,
            stops: const [0.0, 0.55, 1.0],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Stack(
          children: [
            // Celestial glow synced with time of day
            Positioned.fill(
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                alignment: skyTheme.glowAlignment,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        skyTheme.glowColor.withValues(alpha: 0.45),
                        skyTheme.glowColor.withValues(alpha: 0.14),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Subtle architectural rings
            Positioned(
              top: 48,
              left: -48,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -36,
              right: -28,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(18, topPadding + 8, 18, 24),
              child: Column(
                children: [
                  // Top Bar
                  Row(
                    children: [
                      _GlassIconButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        onPressed: onBack,
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            const Text(
                              'مواقيت الصلاة',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.16),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    skyTheme.icon,
                                    size: 13,
                                    color: skyTheme.glowColor,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    skyTheme.periodLabel,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white.withValues(alpha: 0.92),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      _GlassIconButton(
                        icon: Icons.my_location_rounded,
                        onPressed: onLocationTap,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Location pill
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onLocationTap,
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.11),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.place_rounded,
                              size: 14,
                              color: skyTheme.accentColor,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                locationAddress,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: Colors.white.withValues(alpha: 0.72),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  // Unified Glassmorphic Next Prayer Spotlight
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.18),
                          Colors.white.withValues(alpha: 0.07),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.14),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: skyTheme.accentColor.withValues(
                                        alpha: 0.22,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: skyTheme.accentColor.withValues(
                                          alpha: 0.45,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      'الصلاة القادمة',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: skyTheme.glowColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    next.nameAr,
                                    style: const TextStyle(
                                      fontSize: 27,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      height: 1.1,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'موعد الأذان ${PrayerTimesService.formatTime(next.time)} $nextPeriod',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white.withValues(
                                        alpha: 0.82,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: 78,
                              height: 78,
                              child: CustomPaint(
                                painter: _ArcProgressPainter(
                                  progress: progress,
                                  trackColor: Colors.white.withValues(
                                    alpha: 0.16,
                                  ),
                                  progressColor: skyTheme.accentColor,
                                  glowColor: skyTheme.glowColor,
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${(progress * 100).round()}%',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        'منقضي',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white.withValues(
                                            alpha: 0.72,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.10),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.hourglass_bottom_rounded,
                                size: 16,
                                color: skyTheme.glowColor,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'متبقي على الأذان',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                              const Spacer(),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _CountdownUnit(
                                      value: parts.isNotEmpty ? parts[0] : '00',
                                      label: 'س',
                                    ),
                                    const _CountdownColon(),
                                    _CountdownUnit(
                                      value: parts.length > 1 ? parts[1] : '00',
                                      label: 'د',
                                    ),
                                    const _CountdownColon(),
                                    _CountdownUnit(
                                      value: parts.length > 2 ? parts[2] : '00',
                                      label: 'ث',
                                      accent: skyTheme.glowColor,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateNavigatorCard extends StatelessWidget {
  const _DateNavigatorCard({
    required this.date,
    required this.skyTheme,
    required this.isViewingToday,
    required this.prevEnabled,
    required this.nextEnabled,
    required this.onPrevDate,
    required this.onNextDate,
    required this.onJumpToday,
    required this.onHijriTap,
  });

  final DateTime date;
  final PrayerSkyTheme skyTheme;
  final bool isViewingToday;
  final bool prevEnabled;
  final bool nextEnabled;
  final VoidCallback onPrevDate;
  final VoidCallback onNextDate;
  final VoidCallback onJumpToday;
  final VoidCallback onHijriTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    final accent = isDark ? skyTheme.accentColor : skyTheme.primaryHeaderColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppScreenColors.surface(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppScreenColors.border(context),
        ),
        boxShadow: [
          BoxShadow(
            color: AppScreenColors.shadow(context),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          _DayStepButton(
            icon: Icons.chevron_right_rounded,
            enabled: prevEnabled,
            accent: accent,
            onTap: onPrevDate,
          ),
          Expanded(
            child: InkWell(
              onTap: onHijriTap,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${PrayerTimesService.weekdayName(date)} • ${PrayerTimesService.gregorianDateText(date)}',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppScreenColors.text(context),
                          ),
                        ),
                        if (!isViewingToday) ...[
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: onJumpToday,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'اليوم',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: accent,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.calendar_month_rounded,
                          size: 13,
                          color: accent,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          PrayerTimesService.hijriDateText(date),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          _DayStepButton(
            icon: Icons.chevron_left_rounded,
            enabled: nextEnabled,
            accent: accent,
            onTap: onNextDate,
          ),
        ],
      ),
    );
  }
}

class _DayStepButton extends StatelessWidget {
  const _DayStepButton({
    required this.icon,
    required this.enabled,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: enabled
          ? accent.withValues(alpha: 0.10)
          : AppScreenColors.surfaceAlt(context),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(
            icon,
            size: 22,
            color: enabled
                ? accent
                : AppScreenColors.muted(context).withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}

class _PrayerScheduleCard extends StatelessWidget {
  const _PrayerScheduleCard({
    required this.prayer,
    required this.skyTheme,
    required this.onAlarmChanged,
  });

  final Prayer prayer;
  final PrayerSkyTheme skyTheme;
  final ValueChanged<bool> onAlarmChanged;

  bool get _isPassed => prayer.statusLabel == 'انتهت';

  @override
  Widget build(BuildContext context) {
    if (prayer.isActive) {
      return _ActivePrayerScheduleCard(
        prayer: prayer,
        skyTheme: skyTheme,
        onAlarmChanged: onAlarmChanged,
      );
    }

    final isDark = AppScreenColors.isDark(context);
    final accent = isDark ? skyTheme.accentColor : skyTheme.primaryHeaderColor;

    return Opacity(
      opacity: _isPassed ? 0.62 : 1.0,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppScreenColors.surface(context),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _isPassed
                ? AppScreenColors.border(context)
                : accent.withValues(alpha: isDark ? 0.18 : 0.10),
          ),
          boxShadow: [
            BoxShadow(
              color: AppScreenColors.shadow(context),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            _PrayerIconBadge(type: prayer.type, size: 44, iconSize: 21),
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
                          color: AppScreenColors.text(context),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _StatusChip(
                        label: prayer.isSunrise
                            ? 'شروق'
                            : (prayer.statusLabel ?? ''),
                        isPassed: _isPassed,
                        accent: accent,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        prayer.time,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: AppScreenColors.text(context),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        prayer.periodSuffix,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppScreenColors.muted(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (!prayer.isSunrise)
              _InlineAlarmPill(
                enabled: prayer.alarmOn,
                muted: _isPassed,
                activeColor: accent,
                onTap: () => onAlarmChanged(!prayer.alarmOn),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActivePrayerScheduleCard extends StatelessWidget {
  const _ActivePrayerScheduleCard({
    required this.prayer,
    required this.skyTheme,
    required this.onAlarmChanged,
  });

  final Prayer prayer;
  final PrayerSkyTheme skyTheme;
  final ValueChanged<bool> onAlarmChanged;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [
            skyTheme.gradientColors.first,
            skyTheme.gradientColors[1],
            skyTheme.gradientColors.last,
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        border: Border.all(
          color: skyTheme.accentColor.withValues(alpha: 0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: skyTheme.gradientColors.first.withValues(alpha: 0.34),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.24),
                  ),
                ),
                child: Icon(
                  _PrayerIconBadge.iconFor(prayer.type),
                  size: 22,
                  color: skyTheme.glowColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          prayer.nameAr,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: skyTheme.accentColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'القادمة',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0A1622),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          prayer.time,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          prayer.periodSuffix,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!prayer.isSunrise)
                _InlineAlarmPill(
                  enabled: prayer.alarmOn,
                  muted: false,
                  activeColor: skyTheme.glowColor,
                  onDark: true,
                  onTap: () => onAlarmChanged(!prayer.alarmOn),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: prayer.progress ?? 0,
              minHeight: 5,
              backgroundColor: Colors.white.withValues(alpha: 0.18),
              valueColor: AlwaysStoppedAnimation(skyTheme.glowColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineAlarmPill extends StatelessWidget {
  const _InlineAlarmPill({
    required this.enabled,
    required this.muted,
    required this.activeColor,
    required this.onTap,
    this.onDark = false,
  });

  final bool enabled;
  final bool muted;
  final Color activeColor;
  final VoidCallback onTap;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final bgColor = onDark
        ? (enabled
              ? Colors.white.withValues(alpha: 0.18)
              : Colors.black.withValues(alpha: 0.22))
        : (enabled
              ? activeColor.withValues(alpha: 0.12)
              : AppScreenColors.surfaceAlt(context));

    final fgColor = onDark
        ? (enabled ? Colors.white : Colors.white.withValues(alpha: 0.55))
        : (enabled ? activeColor : AppScreenColors.muted(context));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: muted ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: onDark
                  ? Colors.white.withValues(alpha: enabled ? 0.30 : 0.12)
                  : (enabled
                        ? activeColor.withValues(alpha: 0.28)
                        : AppScreenColors.border(context)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                enabled
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_off_outlined,
                size: 16,
                color: fgColor,
              ),
              const SizedBox(width: 5),
              Text(
                enabled ? 'مفعّل' : 'صامت',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: fgColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.isPassed,
    required this.accent,
  });

  final String label;
  final bool isPassed;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    if (label.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isPassed
            ? AppScreenColors.surfaceAlt(context)
            : accent.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: isPassed ? AppScreenColors.muted(context) : accent,
        ),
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

  static IconData iconFor(PrayerTimeType type) {
    return switch (type) {
      PrayerTimeType.fajr => Icons.wb_twilight_rounded,
      PrayerTimeType.sunrise => Icons.wb_sunny_rounded,
      PrayerTimeType.dhuhr => Icons.light_mode_rounded,
      PrayerTimeType.asr => Icons.wb_cloudy_rounded,
      PrayerTimeType.maghrib => Icons.nights_stay_rounded,
      PrayerTimeType.isha => Icons.bedtime_rounded,
    };
  }

  static (Color bg, Color fg) _colors(PrayerTimeType type, bool isDark) {
    if (isDark) {
      return switch (type) {
        PrayerTimeType.fajr => (
          const Color(0xFF1F2B4D),
          const Color(0xFF8FB4FF),
        ),
        PrayerTimeType.sunrise => (
          const Color(0xFF3E2A14),
          const Color(0xFFFFB74D),
        ),
        PrayerTimeType.dhuhr => (
          const Color(0xFF383010),
          const Color(0xFFFFD54F),
        ),
        PrayerTimeType.asr => (
          const Color(0xFF3D2218),
          const Color(0xFFFF8A65),
        ),
        PrayerTimeType.maghrib => (
          const Color(0xFF3A1D2E),
          const Color(0xFFF48FB1),
        ),
        PrayerTimeType.isha => (
          const Color(0xFF142D2E),
          const Color(0xFF4DB6AC),
        ),
      };
    }

    return switch (type) {
      PrayerTimeType.fajr => (
        const Color(0xFFE8EEFA),
        const Color(0xFF3949AB),
      ),
      PrayerTimeType.sunrise => (
        const Color(0xFFFFF3E0),
        const Color(0xFFEF6C00),
      ),
      PrayerTimeType.dhuhr => (
        const Color(0xFFFFF8E1),
        const Color(0xFFC68A00),
      ),
      PrayerTimeType.asr => (
        const Color(0xFFFBE9E7),
        const Color(0xFFD84315),
      ),
      PrayerTimeType.maghrib => (
        const Color(0xFFFCE4EC),
        const Color(0xFFC2185B),
      ),
      PrayerTimeType.isha => (
        const Color(0xFFE0F2F1),
        const Color(0xFF00695C),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    final (bg, fg) = _colors(type, isDark);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: Icon(iconFor(type), size: iconSize, color: fg),
    );
  }
}

class _CountdownUnit extends StatelessWidget {
  const _CountdownUnit({
    required this.value,
    required this.label,
    this.accent,
  });

  final String value;
  final String label;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: accent ?? Colors.white,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: Colors.white.withValues(alpha: 0.65),
          ),
        ),
      ],
    );
  }
}

class _CountdownColon extends StatelessWidget {
  const _CountdownColon();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Text(
        ':',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: Colors.white.withValues(alpha: 0.50),
        ),
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({required this.icon, required this.onPressed});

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
          width: 40,
          height: 40,
          child: Icon(icon, size: 19, color: Colors.white),
        ),
      ),
    );
  }
}

class _ArcProgressPainter extends CustomPainter {
  const _ArcProgressPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.glowColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final Color glowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0) return;

    final sweep = math.pi * 2 * clamped;
    final activePaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: -math.pi / 2 + math.pi * 2,
        colors: [progressColor, glowColor, progressColor],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, sweep, false, activePaint);
  }

  @override
  bool shouldRepaint(covariant _ArcProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.glowColor != glowColor;
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView({required this.skyTheme, required this.onBack});

  final PrayerSkyTheme skyTheme;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 170 + MediaQuery.paddingOf(context).top,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: skyTheme.gradientColors,
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(36),
              bottomRight: Radius.circular(36),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Align(
                alignment: Alignment.topRight,
                child: _GlassIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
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
                    color: skyTheme.accentColor,
                    strokeWidth: 3,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'جاري حساب المواقيت...',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppScreenColors.muted(context),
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
    required this.skyTheme,
    required this.onBack,
    required this.onSetLocation,
  });

  final PrayerSkyTheme skyTheme;
  final VoidCallback onBack;
  final VoidCallback onSetLocation;

  @override
  Widget build(BuildContext context) {
    final isDark = AppScreenColors.isDark(context);
    final accent = isDark ? skyTheme.accentColor : skyTheme.primaryHeaderColor;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            height: 160 + MediaQuery.paddingOf(context).top,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: skyTheme.gradientColors,
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(36),
                bottomRight: Radius.circular(36),
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    _GlassIconButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      onPressed: onBack,
                    ),
                    const Expanded(
                      child: Text(
                        'مواقيت الصلاة',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 40),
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
                    color: accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.location_searching_rounded,
                    size: 42,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'حدد موقعك لعرض المواقيت',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppScreenColors.text(context),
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
                    color: AppScreenColors.muted(context),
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
                      backgroundColor: accent,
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
