import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _appDarkModePrefsKey = 'moamen_dark_mode_enabled';

class AppThemeController {
  AppThemeController._();

  static final ValueNotifier<bool> isDark = ValueNotifier<bool>(false);

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    isDark.value = prefs.getBool(_appDarkModePrefsKey) ?? false;
  }

  static Future<void> setDark(bool value) async {
    if (isDark.value == value) return;
    isDark.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_appDarkModePrefsKey, value);
  }

  static Future<void> toggleWithReveal(
    BuildContext context, {
    required Offset origin,
  }) async {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    final media = MediaQuery.maybeOf(context);
    if (overlay == null || media == null) {
      await setDark(!isDark.value);
      return;
    }

    final oldDark = isDark.value;
    final oldColor = oldDark
        ? AppThemeColors.darkBackground
        : AppThemeColors.lightBackground;
    final glowColor = oldDark
        ? AppThemeColors.goldSoft
        : AppThemeColors.emeraldBright;
    final size = media.size;
    final radius = _maxRevealRadius(origin, size);
    final animation = ValueNotifier<double>(0);

    final entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: AnimatedBuilder(
          animation: animation,
          builder: (_, __) => _ThemeRevealOverlay(
            progress: animation.value,
            origin: origin,
            radius: radius,
            oldColor: oldColor,
            glowColor: glowColor,
          ),
        ),
      ),
    );

    overlay.insert(entry);
    await setDark(!oldDark);

    final controller = AnimationController(
      vsync: overlay,
      duration: const Duration(milliseconds: 720),
    );
    final curved = CurvedAnimation(
      parent: controller,
      curve: Curves.easeInOutCubicEmphasized,
    );
    void listener() => animation.value = curved.value;
    curved.addListener(listener);

    try {
      await controller.forward();
    } finally {
      curved.removeListener(listener);
      controller.dispose();
      animation.dispose();
      entry.remove();
    }
  }

  static double _maxRevealRadius(Offset origin, Size size) {
    final distances = [
      (origin - Offset.zero).distance,
      (origin - Offset(size.width, 0)).distance,
      (origin - Offset(0, size.height)).distance,
      (origin - Offset(size.width, size.height)).distance,
    ];
    return distances.reduce(math.max) + 24;
  }
}

/// Shared theme lookups for screens that need context-aware colors.
abstract final class AppScreenColors {
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color background(BuildContext context) =>
      AppThemeColors.background(isDark(context));

  static Color surface(BuildContext context) =>
      AppThemeColors.surface(isDark(context));

  static Color surfaceAlt(BuildContext context) =>
      AppThemeColors.surfaceAlt(isDark(context));

  static Color text(BuildContext context) =>
      AppThemeColors.text(isDark(context));

  static Color muted(BuildContext context) =>
      AppThemeColors.muted(isDark(context));

  static Color border(BuildContext context) =>
      AppThemeColors.border(isDark(context));

  static Color shadow(BuildContext context) =>
      AppThemeColors.shadow(isDark(context));
}

class AppThemeColors {
  AppThemeColors._();

  static const Color lightBackground = Color(0xFFF7F8F9);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFF9FAF9);
  static const Color lightText = Color(0xFF102D25);
  static const Color lightMuted = Color(0xFF6F7A75);

  static const Color darkBackground = Color(0xFF071313);
  static const Color darkSurface = Color(0xFF0D1C1B);
  static const Color darkSurfaceAlt = Color(0xFF122725);
  static const Color darkText = Color(0xFFF2F7F4);
  static const Color darkMuted = Color(0xFFA8BBB4);

  static const Color emerald = Color(0xFF1E8B6F);
  static const Color emeraldDark = Color(0xFF0D5B47);
  static const Color emeraldBright = Color(0xFF42C6A3);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldSoft = Color(0xFFFFE9A7);

  static Color background(bool dark) => dark ? darkBackground : lightBackground;
  static Color surface(bool dark) => dark ? darkSurface : lightSurface;
  static Color surfaceAlt(bool dark) => dark ? darkSurfaceAlt : lightSurfaceAlt;
  static Color text(bool dark) => dark ? darkText : lightText;
  static Color muted(bool dark) => dark ? darkMuted : lightMuted;
  static Color border(bool dark) => dark
      ? Colors.white.withValues(alpha: 0.10)
      : Colors.black.withValues(alpha: 0.08);
  static Color shadow(bool dark) => dark
      ? Colors.black.withValues(alpha: 0.32)
      : Colors.black.withValues(alpha: 0.06);
}

class AppThemes {
  AppThemes._();

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppThemeColors.lightBackground,
      primaryColor: AppThemeColors.emerald,
      colorScheme: const ColorScheme.light(
        primary: AppThemeColors.emerald,
        secondary: AppThemeColors.gold,
        surface: AppThemeColors.lightSurface,
        onSurface: AppThemeColors.lightText,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppThemeColors.lightBackground,
        foregroundColor: AppThemeColors.lightText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      fontFamily: 'NotoSansArabic',
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppThemeColors.darkBackground,
      primaryColor: AppThemeColors.emeraldBright,
      colorScheme: const ColorScheme.dark(
        primary: AppThemeColors.emeraldBright,
        secondary: AppThemeColors.gold,
        surface: AppThemeColors.darkSurface,
        onSurface: AppThemeColors.darkText,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppThemeColors.darkBackground,
        foregroundColor: AppThemeColors.darkText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppThemeColors.darkSurfaceAlt,
        contentTextStyle: TextStyle(
          color: AppThemeColors.darkText,
          fontFamily: 'NotoSansArabic',
        ),
      ),
      fontFamily: 'NotoSansArabic',
    );
  }
}

class _CircularRevealMaskClipper extends CustomClipper<Path> {
  const _CircularRevealMaskClipper({
    required this.origin,
    required this.radius,
  });

  final Offset origin;
  final double radius;

  @override
  Path getClip(Size size) {
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: origin, radius: radius));
  }

  @override
  bool shouldReclip(_CircularRevealMaskClipper oldClipper) {
    return origin != oldClipper.origin || radius != oldClipper.radius;
  }
}

class _ThemeRevealOverlay extends StatelessWidget {
  const _ThemeRevealOverlay({
    required this.progress,
    required this.origin,
    required this.radius,
    required this.oldColor,
    required this.glowColor,
  });

  final double progress;
  final Offset origin;
  final double radius;
  final Color oldColor;
  final Color glowColor;

  @override
  Widget build(BuildContext context) {
    final revealRadius = radius * progress;
    final ringSize = revealRadius * 2;

    return Stack(
      fit: StackFit.expand,
      children: [
        ClipPath(
          clipper: _CircularRevealMaskClipper(
            origin: origin,
            radius: revealRadius,
          ),
          child: ColoredBox(color: oldColor),
        ),
        if (progress > 0)
          Positioned(
            left: origin.dx - revealRadius,
            top: origin.dy - revealRadius,
            width: ringSize,
            height: ringSize,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.transparent,
                    Colors.transparent,
                    glowColor.withValues(alpha: 0.42 * (1 - progress)),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.86, 0.95, 1.0],
                ),
              ),
            ),
          ),
        CustomPaint(
          painter: _ThemeRevealSparkPainter(
            origin: origin,
            radius: revealRadius,
            progress: progress,
            color: glowColor,
          ),
        ),
      ],
    );
  }
}

class _ThemeRevealSparkPainter extends CustomPainter {
  const _ThemeRevealSparkPainter({
    required this.origin,
    required this.radius,
    required this.progress,
    required this.color,
  });

  final Offset origin;
  final double radius;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 0.96) return;
    final paint = Paint()
      ..color = color.withValues(alpha: (1 - progress) * 0.58)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final angle = (math.pi * 2 / 12) * i;
      final start = radius + 8 + (i % 2) * 5;
      final length = 8 + (1 - progress) * 20;
      final from =
          origin + Offset(math.cos(angle) * start, math.sin(angle) * start);
      final to =
          origin +
          Offset(
            math.cos(angle) * (start + length),
            math.sin(angle) * (start + length),
          );
      canvas.drawLine(from, to, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ThemeRevealSparkPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.origin != origin;
}
