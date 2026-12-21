import 'package:flutter/material.dart';
import 'package:moamen_app/prayer_times_service.dart';

/// Time-of-day sky palette matching the HomeScreen's atmospheric transitions.
class PrayerSkyTheme {
  const PrayerSkyTheme({
    required this.gradientColors,
    required this.accentColor,
    required this.glowColor,
    required this.pageBackground,
    required this.glowAlignment,
    required this.icon,
    required this.isDark,
    required this.periodLabel,
  });

  final List<Color> gradientColors;
  final Color accentColor;
  final Color glowColor;
  final Color pageBackground;
  final Alignment glowAlignment;
  final IconData icon;
  final bool isDark;
  final String periodLabel;

  Color get primaryHeaderColor => gradientColors.first;
  Color get secondaryHeaderColor => gradientColors.last;

  static PrayerSkyTheme forPrayerTimes(DailyPrayerTimes? prayerTimes) {
    final now = prayerTimes?.date ?? DateTime.now();
    if (prayerTimes == null) {
      return fallback(now);
    }

    final fajr = prayerTimes.itemFor(PrayerTimeType.fajr).time;
    final sunrise = prayerTimes.itemFor(PrayerTimeType.sunrise).time;
    final dhuhr = prayerTimes.itemFor(PrayerTimeType.dhuhr).time;
    final asr = prayerTimes.itemFor(PrayerTimeType.asr).time;
    final maghrib = prayerTimes.itemFor(PrayerTimeType.maghrib).time;
    final isha = prayerTimes.itemFor(PrayerTimeType.isha).time;

    if (now.isBefore(fajr)) {
      return preFajr();
    }
    if (_isBetween(now, fajr, sunrise)) {
      return dawn(_progressBetween(now, fajr, sunrise));
    }
    if (_isBetween(now, sunrise, dhuhr)) {
      return morning(_progressBetween(now, sunrise, dhuhr));
    }
    if (_isBetween(now, dhuhr, asr)) {
      return midday(_progressBetween(now, dhuhr, asr));
    }
    if (_isBetween(now, asr, maghrib)) {
      return asrToMaghrib(_progressBetween(now, asr, maghrib));
    }
    if (_isBetween(now, maghrib, isha)) {
      return maghribToIsha(_progressBetween(now, maghrib, isha));
    }
    if (now.isAfter(isha) || now.isAtSameMomentAs(isha)) {
      return PrayerSkyTheme.isha();
    }
    return midday(0.5);
  }

  static PrayerSkyTheme fallback(DateTime now) {
    final hour = now.hour + (now.minute / 60);

    if (hour >= 4.0 && hour < 6.0) {
      return dawn(((hour - 4.0) / 2.0).clamp(0.0, 1.0));
    }
    if (hour >= 6.0 && hour < 12.0) {
      return morning(((hour - 6.0) / 6.0).clamp(0.0, 1.0));
    }
    if (hour >= 12.0 && hour < 15.25) {
      return midday(((hour - 12.0) / 3.25).clamp(0.0, 1.0));
    }
    if (hour >= 15.25 && hour < 18.0) {
      return asrToMaghrib(((hour - 15.25) / 2.75).clamp(0.0, 1.0));
    }
    if (hour >= 18.0 && hour < 19.75) {
      return maghribToIsha(((hour - 18.0) / 1.75).clamp(0.0, 1.0));
    }
    if (hour >= 19.75 || hour < 1.5) {
      return isha();
    }
    return preFajr();
  }

  static bool _isBetween(DateTime value, DateTime start, DateTime end) {
    final startsNowOrEarlier =
        value.isAfter(start) || value.isAtSameMomentAs(start);
    return startsNowOrEarlier && value.isBefore(end);
  }

  static double _progressBetween(DateTime value, DateTime start, DateTime end) {
    final totalSeconds = end.difference(start).inSeconds;
    if (totalSeconds <= 0) return 0;
    return (value.difference(start).inSeconds / totalSeconds)
        .clamp(0.0, 1.0)
        .toDouble();
  }

  static PrayerSkyTheme morning(double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    return PrayerSkyTheme(
      gradientColors: [
        Color.lerp(const Color(0xFF163F73), const Color(0xFF0D3B6E), t)!,
        Color.lerp(const Color(0xFF2B5E8E), const Color(0xFF155994), t)!,
        Color.lerp(const Color(0xFFB06A5E), const Color(0xFF2274B0), t)!,
      ],
      accentColor: Color.lerp(
        const Color(0xFFFF9671),
        const Color(0xFF5AC8FA),
        t,
      )!,
      glowColor: Color.lerp(
        const Color(0xFFFFC19E),
        const Color(0xFFA8E1FF),
        t,
      )!,
      pageBackground: const Color(0xFFE9EFF3),
      glowAlignment: Alignment(0.78 - (t * 0.55), 0.10 - (t * 0.85)),
      icon: Icons.wb_sunny_outlined,
      isDark: false,
      periodLabel: 'ضحى مشرق',
    );
  }

  static PrayerSkyTheme midday(double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    return PrayerSkyTheme(
      gradientColors: [
        Color.lerp(const Color(0xFF0D3B6E), const Color(0xFF0F3D6E), t)!,
        Color.lerp(const Color(0xFF155994), const Color(0xFF1F5B8C), t)!,
        Color.lerp(const Color(0xFF2274B0), const Color(0xFF6B6A6E), t)!,
      ],
      accentColor: Color.lerp(
        const Color(0xFF5AC8FA),
        const Color(0xFF7DD3FC),
        t,
      )!,
      glowColor: Color.lerp(
        const Color(0xFFA8E1FF),
        const Color(0xFFFFDBA8),
        t,
      )!,
      pageBackground: const Color(0xFFE7EEF2),
      glowAlignment: Alignment(0.20 - (t * 0.72), -0.82 + (t * 0.28)),
      icon: Icons.wb_sunny_outlined,
      isDark: false,
      periodLabel: 'وقت الظهيرة',
    );
  }

  static PrayerSkyTheme asrToMaghrib(double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    return PrayerSkyTheme(
      gradientColors: [
        Color.lerp(const Color(0xFF0F3D6E), const Color(0xFF1D284D), t)!,
        Color.lerp(const Color(0xFF1F5B8C), const Color(0xFF633358), t)!,
        Color.lerp(const Color(0xFF8E6E58), const Color(0xFFC45646), t)!,
      ],
      accentColor: Color.lerp(
        const Color(0xFFEF9A53),
        const Color(0xFFFF6B6B),
        t,
      )!,
      glowColor: Color.lerp(
        const Color(0xFFFFCA8A),
        const Color(0xFFFF8364),
        t,
      )!,
      pageBackground: const Color(0xFFEEEAE6),
      glowAlignment: Alignment(-0.55 - 0.32 * t, -0.35 + 0.58 * t),
      icon: t < 0.5 ? Icons.wb_cloudy_outlined : Icons.wb_twilight,
      isDark: false,
      periodLabel: t < 0.5 ? 'أصيل العصر' : 'قبيل الغروب',
    );
  }

  static PrayerSkyTheme maghribToIsha(double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    return PrayerSkyTheme(
      gradientColors: [
        Color.lerp(const Color(0xFF1D284D), const Color(0xFF081126), t)!,
        Color.lerp(const Color(0xFF633358), const Color(0xFF0F1E3D), t)!,
        Color.lerp(const Color(0xFFC45646), const Color(0xFF192E54), t)!,
      ],
      accentColor: Color.lerp(
        const Color(0xFFFF6B6B),
        const Color(0xFF8E9EFF),
        t,
      )!,
      glowColor: Color.lerp(
        const Color(0xFFFF8364),
        const Color(0xFF8FB4FF),
        t,
      )!,
      pageBackground: const Color(0xFFE8ECF2),
      glowAlignment: Alignment(-0.88 + 1.66 * t, 0.22 - 0.86 * t),
      icon: t < 0.5 ? Icons.wb_twilight : Icons.nightlight_outlined,
      isDark: t >= 0.45,
      periodLabel: t < 0.5 ? 'شفق المغرب' : 'غسق الليل',
    );
  }

  static PrayerSkyTheme isha() {
    return const PrayerSkyTheme(
      gradientColors: [Color(0xFF081126), Color(0xFF0F1E3D), Color(0xFF192E54)],
      accentColor: Color(0xFF8E9EFF),
      glowColor: Color(0xFF9EC0FF),
      pageBackground: Color(0xFFE8ECF2),
      glowAlignment: Alignment(0.78, -0.64),
      icon: Icons.nightlight_outlined,
      isDark: true,
      periodLabel: 'سكون الليل',
    );
  }

  static PrayerSkyTheme preFajr() {
    return const PrayerSkyTheme(
      gradientColors: [Color(0xFF050A18), Color(0xFF0A132B), Color(0xFF122042)],
      accentColor: Color(0xFF9CB4FF),
      glowColor: Color(0xFF7D9BFF),
      pageBackground: Color(0xFFE8ECF2),
      glowAlignment: Alignment(0.80, -0.72),
      icon: Icons.nights_stay_outlined,
      isDark: true,
      periodLabel: 'وقت السحر',
    );
  }

  static PrayerSkyTheme dawn(double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    return PrayerSkyTheme(
      gradientColors: [
        Color.lerp(const Color(0xFF0B1430), const Color(0xFF163F73), t)!,
        Color.lerp(const Color(0xFF1A2B56), const Color(0xFF2B5E8E), t)!,
        Color.lerp(const Color(0xFF3C3D6E), const Color(0xFFB06A5E), t)!,
      ],
      accentColor: Color.lerp(
        const Color(0xFF7FA8FF),
        const Color(0xFFFF9671),
        t,
      )!,
      glowColor: Color.lerp(
        const Color(0xFF8EB2FF),
        const Color(0xFFFFC19E),
        t,
      )!,
      pageBackground: const Color(0xFFE9EFF3),
      glowAlignment: Alignment(0.65 + (t * 0.13), 0.38 - (t * 0.28)),
      icon: Icons.wb_twilight,
      isDark: t < 0.45,
      periodLabel: 'نور الفجر',
    );
  }
}
