import 'dart:math' as math;\nimport 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _appDarkModePrefsKey = 'moamen_dark_mode_enabled';

class AppThemeController {
  AppThemeController._();

  static final ValueNotifier<bool> isDark = ValueNotifier<bool>(false);

  /// The whole visible page is captured just before switching themes, matching
  /// Telegram's reveal: the old page stays visible outside the expanding circle.
  static final GlobalKey captureKey = GlobalKey();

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

  static bool _isTransitioning = false;

  /// يحافظ على لقطة واحدة من الواجهة القديمة ثم يذيبها تدريجيًا فوق الثيم الجديد.
  /// ده أخف من قصّ دائرة متحركة على الشاشة كلها في كل frame.
  /// Telegram-style circular reveal: the new theme opens from the tap point,
  /// while one captured frame of the previous theme remains outside the circle.
  static Future<void> toggleWithReveal(BuildContext context) async {
    if (_isTransitioning) return;

    final media = MediaQuery.maybeOf(context);
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    final renderObject = context.findRenderObject();
    final triggerBox = renderObject is RenderBox && renderObject.hasSize
        ? renderObject
        : null;
    final origin = triggerBox == null
        ? media?.size.center(Offset.zero)
        : triggerBox.localToGlobal(
            triggerBox.size.center(Offset.zero),
          );
    final nextDark = !isDark.value;

    if (media == null ||
        media.disableAnimations ||
        overlay == null ||
        origin == null) {
      await setDark(nextDark);
      return;
    }

    _isTransitioning = true;
    ui.Image? oldFrame;
    OverlayEntry? entry;
    AnimationController? controller;

    try {
      oldFrame = await _captureCurrentFrame(
        pixelRatio: media.devicePixelRatio,
      );
      final frame = oldFrame;
      if (frame == null) {
        await setDark(nextDark);
        return;
      }

      final screenSize = media.size;
      final corners = <Offset>[
        Offset.zero,
        Offset(screenSize.width, 0),
        Offset(0, screenSize.height),
        Offset(screenSize.width, screenSize.height),
      ];
      var maxRadius = 0.0;
      for (final corner in corners) {
        maxRadius = math.max(maxRadius, (corner - origin).distance);
      }

      controller = AnimationController(
        vsync: overlay,
        duration: const Duration(milliseconds: 480),
      );
      final reveal = CurvedAnimation(
        parent: controller,
        curve: Curves.easeInOutCubic,
      );

      entry = OverlayEntry(
        builder: (_) => Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: reveal,
              builder: (context, child) => ClipPath(
                clipper: _OutsideRevealCircleClipper(
                  center: origin,
                  radius: maxRadius * reveal.value + 1,
                ),
                clipBehavior: Clip.antiAlias,
                child: child,
              ),
              child: RawImage(
                image: frame,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
        ),
      );

      // The captured old screen stays on top while the new theme is built
      // underneath. The growing circular hole reveals the new theme.
      overlay.insert(entry);
      await setDark(nextDark);
      await controller.forward();
    } finally {
      entry?.remove();
      controller?.dispose();
      oldFrame?.dispose();
      _isTransitioning = false;
    }
  }

  static Future<ui.Image?> _captureCurrentFrame({
    required double pixelRatio,
  }) async {
    try {
      final boundary =
          captureKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      // One screen capture only; cap resolution to keep the transition light.
      final safePixelRatio = math.min(
        math.max(pixelRatio, 1.0),
        2.0,
      ).toDouble();
      return await boundary?.toImage(pixelRatio: safePixelRatio);
    } catch (_) {
      return null;
    }
  }

}


/// Clips away the expanding circle so the previous theme remains visible
/// everywhere except inside the reveal.
class _OutsideRevealCircleClipper extends CustomClipper<Path> {
  const _OutsideRevealCircleClipper({
    required this.center,
    required this.radius,
  });

  final Offset center;
  final double radius;

  @override
  Path getClip(Size size) {
    final path = Path()..fillType = PathFillType.evenOdd;
    path.addRect(Offset.zero & size);
    path.addOval(Rect.fromCircle(center: center, radius: radius));
    return path;
  }

  @override
  bool shouldReclip(covariant _OutsideRevealCircleClipper oldClipper) =>
      oldClipper.center != center || oldClipper.radius != radius;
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

/// ألوان صفحة منبّه الصلاة.
///
/// الدارك مأخوذ من الصور المرجعية (أسود، كروت 1A، شيت 1E، شيبس 404040)،
/// واللايت نسخة مقابلة بنفس الشكل. السماوي #78D3FF هو لون التمييز في الاتنين،
/// وبيتقفل لدرجة أغمق في اللايت عشان يفضل مقروء على الخلفية الفاتحة.
@immutable
class FajrAlarmColors {
  const FajrAlarmColors({
    required this.background,
    required this.card,
    required this.sheet,
    required this.sheetCard,
    required this.pillInactive,
    required this.chip,
    required this.border,
    required this.shadow,
    required this.accent,
    required this.accentText,
    required this.onAccent,
    required this.text,
    required this.muted,
    required this.divider,
    required this.trackOff,
    required this.danger,
  });

  /// خلفية الصفحة.
  final Color background;

  /// الكروت في القائمة.
  final Color card;

  /// خلفية الشيت السفلي.
  final Color sheet;

  /// كروت جوه الشيت، أفتح من خلفية الشيت في الدارك.
  final Color sheetCard;

  /// الشرائح غير المختارة.
  final Color pillInactive;

  /// دوائر أيام التكرار (محايدة، مش بلون التمييز).
  final Color chip;

  /// حد رفيع حوالين الكروت في الدارك. شفاف في اللايت.
  final Color border;

  /// ظل ناعم تحت الكروت في اللايت. شفاف في الدارك.
  final Color shadow;

  /// السماوي الممتلئ: المفتاح، الشرائح المختارة، زر الإضافة، دوائر الأيام.
  final Color accent;

  /// السماوي كنص على الخلفية (تم، إلغاء، كل يوم).
  final Color accentText;

  /// الحبر اللي يتكتب فوق [accent].
  final Color onAccent;

  /// النص الأساسي.
  final Color text;

  /// النص الثانوي.
  final Color muted;

  /// الخطوط الفاصلة داخل الكروت.
  final Color divider;

  /// مسار المفتاح وهو مقفول.
  final Color trackOff;

  /// الحذف والتحذير.
  final Color danger;

  static const FajrAlarmColors dark = FajrAlarmColors(
    background: Color(0xFF000000),
    card: Color(0xFF1A1A1A),
    sheet: Color(0xFF1E1E1E),
    sheetCard: Color(0xFF353535),
    pillInactive: Color(0xFF404040),
    chip: Color(0xFF262626),
    border: Color(0x12FFFFFF),
    shadow: Color(0x00000000),
    accent: Color(0xFF78D3FF),
    accentText: Color(0xFF78D3FF),
    onAccent: Color(0xFF06171F),
    text: Color(0xFFFFFFFF),
    muted: Color(0xFF9A9A9A),
    divider: Color(0xFF2C2C2C),
    trackOff: Color(0xFF3A3A3A),
    danger: Color(0xFFFF6B6B),
  );

  static const FajrAlarmColors light = FajrAlarmColors(
    background: Color(0xFFF4F5F7),
    card: Color(0xFFFFFFFF),
    sheet: Color(0xFFF4F5F7),
    sheetCard: Color(0xFFFFFFFF),
    pillInactive: Color(0xFFE9EAEE),
    chip: Color(0xFFE9EAEE),
    border: Color(0x00000000),
    shadow: Color(0x120F172A),
    accent: Color(0xFF1E9FD0),
    accentText: Color(0xFF0E6E92),
    onAccent: Color(0xFF04141C),
    text: Color(0xFF111417),
    muted: Color(0xFF6B7280),
    divider: Color(0xFFEDEEF1),
    trackOff: Color(0xFFD8DAE0),
    danger: Color(0xFFD64545),
  );

  static FajrAlarmColors of(BuildContext context) =>
      AppScreenColors.isDark(context) ? dark : light;

  /// بيدوّب بين نسختين بنفس النسبة، عشان تبديل الدارك/اللايت يمشي بنعومة
  /// بدل ما الألوان تقفز مرة واحدة.
  static FajrAlarmColors lerp(FajrAlarmColors a, FajrAlarmColors b, double t) {
    Color mix(Color x, Color y) => Color.lerp(x, y, t)!;
    return FajrAlarmColors(
      background: mix(a.background, b.background),
      card: mix(a.card, b.card),
      sheet: mix(a.sheet, b.sheet),
      sheetCard: mix(a.sheetCard, b.sheetCard),
      pillInactive: mix(a.pillInactive, b.pillInactive),
      chip: mix(a.chip, b.chip),
      border: mix(a.border, b.border),
      shadow: mix(a.shadow, b.shadow),
      accent: mix(a.accent, b.accent),
      accentText: mix(a.accentText, b.accentText),
      onAccent: mix(a.onAccent, b.onAccent),
      text: mix(a.text, b.text),
      muted: mix(a.muted, b.muted),
      divider: mix(a.divider, b.divider),
      trackOff: mix(a.trackOff, b.trackOff),
      danger: mix(a.danger, b.danger),
    );
  }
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

