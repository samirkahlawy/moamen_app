import 'package:flutter/material.dart';
import 'package:moamen_app/about_app_screen.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/fajr_alarm_screen.dart';
import 'package:moamen_app/forgotten_sunnahs_screen.dart';
import 'package:moamen_app/prophet_info_screen.dart';
import 'package:moamen_app/reflections_screen.dart';
import 'package:moamen_app/settings.dart';
import 'package:moamen_app/zakat_calculator_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.rtl,
      child: SettingsPage(),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppThemeColors.background(isDark),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 24,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                _buildSectionHeader(context),
                const SizedBox(height: 22),
                _buildIntro(context),
                const SizedBox(height: 16),
                _buildFeaturesGrid(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: _FajrAlarmShortcut()),
        const SizedBox(width: 12),
        const _ThemeRevealButton(),
      ],
    );
  }

  Widget _buildIntro(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'مساحات إيمانية',
                style: TextStyle(
                  color: AppThemeColors.text(isDark),
                  fontFamily: 'NotoSansArabic',
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'أدوات ومحتوى يعينك على يوم أجمل',
                style: TextStyle(
                  color: AppThemeColors.muted(isDark),
                  fontFamily: 'NotoSansArabic',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.055)
                : Colors.white.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : AppThemeColors.emerald.withValues(alpha: 0.10),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.grid_view_rounded,
                size: 13,
                color: isDark
                    ? AppThemeColors.emeraldBright
                    : AppThemeColors.emerald,
              ),
              const SizedBox(width: 5),
              Text(
                '٦ أقسام',
                style: TextStyle(
                  color: AppThemeColors.muted(isDark),
                  fontFamily: 'NotoSansArabic',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturesGrid(BuildContext context) {
    final features = [
      _MoreFeature(
        title: 'خواطر',
        subtitle: 'أقوال وحكم',
        iconPath: 'assets/icons/image copy 2.png',
        accentColor: const Color.fromARGB(255, 10, 144, 221),
        destinationPage: const ReflectionsScreen(),
      ),
      _MoreFeature(
        title: 'تعرف على نبيك ﷺ',
        subtitle: 'شرح مختصر لحياته ﷺ',
        iconPath: 'assets/icons/image copy 3.png',
        accentColor: const Color.fromARGB(255, 32, 164, 230),
        destinationPage: const ProphetInfoScreen(),
      ),
      _MoreFeature(
        title: 'احسب الزكاة',
        subtitle: 'حاسبة الزكاة السهلة',
        iconPath: 'assets/icons/image copy.png',
        accentColor: const Color(0xFF9A7A23),
        destinationPage: const ZakatCalculatorScreen(),
      ),
      _MoreFeature(
        title: 'سنن مهجورة',
        subtitle: 'تعرف على السنن',
        iconPath: 'assets/icons/image copy 5.png',
        accentColor: const Color.fromARGB(255, 200, 186, 92),
        destinationPage: const ForgottenSunnahsScreen(),
      ),
      _MoreFeature(
        title: 'عن التطبيق',
        subtitle: 'معلومات عن التطبيق',
        iconPath: 'assets/icons/image copy 6.png',
        accentColor: const Color.fromARGB(255, 82, 0, 165),
        destinationPage: const AboutAppScreen(),
      ),
      _MoreFeature(
        title: 'الإعدادات',
        subtitle: 'تنبيهات الصيام والصلوات',
        iconPath: 'assets/icons/setings.png',
        accentColor: const Color.fromARGB(255, 25, 48, 72),
        destinationPage: const IslamicSettingsScreen(),
      ),
    ];

    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 15,
        mainAxisSpacing: 15,
        childAspectRatio: 0.94,
      ),
      itemCount: features.length,
      itemBuilder: (context, index) => _buildGridItem(context, features[index]),
    );
  }

  Widget _buildGridItem(BuildContext context, _MoreFeature feature) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = feature.accentColor;
    final surface = AppThemeColors.surface(isDark);
    final cardBase = Color.lerp(surface, accent, isDark ? 0.105 : 0.035)!;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.22)
                : accent.withValues(alpha: 0.075),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(25),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            color: cardBase,
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: isDark
                  ? [
                      Color.lerp(AppThemeColors.darkSurface, accent, 0.13)!,
                      AppThemeColors.darkSurface,
                    ]
                  : [
                      Color.lerp(Colors.white, accent, 0.075)!,
                      Colors.white,
                    ],
            ),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.075)
                  : accent.withValues(alpha: 0.16),
              width: 1,
            ),
          ),
          child: InkWell(
            onTap: () {
              Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(builder: (_) => feature.destinationPage),
              );
            },
            borderRadius: BorderRadius.circular(25),
            child: Stack(
              children: [
                Positioned(
                  top: -43,
                  right: -38,
                  child: Container(
                    width: 118,
                    height: 118,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          accent.withValues(alpha: isDark ? 0.16 : 0.105),
                          accent.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -48,
                  left: -40,
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          accent.withValues(alpha: isDark ? 0.09 : 0.055),
                          accent.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(13, 14, 13, 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 78,
                        height: 78,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(alpha: isDark ? 0.12 : 0.94),
                              accent.withValues(alpha: isDark ? 0.19 : 0.12),
                            ],
                          ),
                          border: Border.all(
                            color: accent.withValues(alpha: isDark ? 0.28 : 0.22),
                            width: 1.1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: accent.withValues(alpha: isDark ? 0.12 : 0.10),
                              blurRadius: 16,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Image.asset(
                          feature.iconPath,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        feature.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppThemeColors.text(isDark),
                          fontSize: 13.3,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        feature.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppThemeColors.muted(isDark),
                          fontSize: 10.7,
                          fontWeight: FontWeight.w500,
                          height: 1.25,
                          fontFamily: 'NotoSansArabic',
                        ),
                      ),
                      const SizedBox(height: 13),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'اكتشف المزيد',
                            style: TextStyle(
                              color: isDark
                                  ? Color.lerp(accent, Colors.white, 0.30)
                                  : Color.lerp(accent, AppThemeColors.lightText, 0.10),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'NotoSansArabic',
                            ),
                          ),
                          const SizedBox(width: 5),
                          Container(
                            width: 21,
                            height: 21,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.arrow_back_rounded,
                              size: 12,
                              color: isDark
                                  ? Color.lerp(accent, Colors.white, 0.30)
                                  : accent,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Color _brighten(Color color) => Color.lerp(color, Colors.white, 0.24)!;

}

class _FajrAlarmShortcut extends StatelessWidget {
  const _FajrAlarmShortcut();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const accent = Color(0xFF278D78);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(21),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        height: 58,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(21),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: isDark
                ? [
                    const Color(0xFF15342E),
                    const Color(0xFF10231F),
                  ]
                : [
                    const Color(0xFFFFFFFF),
                    const Color(0xFFEAF5F0),
                  ],
          ),
          border: Border.all(
            color: isDark
                ? accent.withValues(alpha: 0.34)
                : accent.withValues(alpha: 0.18),
          ),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.16)
                  : accent.withValues(alpha: 0.07),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: InkWell(
          onTap: () => Navigator.of(
            context,
            rootNavigator: true,
          ).push(MaterialPageRoute(builder: (_) => const FajrAlarmScreen())),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.20 : 0.10),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accent.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Image.asset(
                    'assets/icons_2/fasting_4224429.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'منبّه الفجر',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppThemeColors.text(isDark),
                          fontFamily: 'NotoSansArabic',
                          fontSize: 13.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'استيقظ لصلاة الفجر',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppThemeColors.muted(isDark),
                          fontFamily: 'NotoSansArabic',
                          fontSize: 9.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_left_rounded,
                  color: isDark ? const Color(0xFF71CDB4) : accent,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeRevealButton extends StatelessWidget {
  const _ThemeRevealButton();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppThemeColors.gold : AppThemeColors.emerald;

    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () async {
          await AppThemeController.toggleWithReveal(context);
        },
        child: Ink(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF142725) : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: accent.withValues(alpha: isDark ? 0.54 : 0.36),
              width: 1.25,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: isDark ? 0.22 : 0.16),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 360),
              transitionBuilder: (child, animation) => RotationTransition(
                turns: Tween<double>(begin: 0.72, end: 1).animate(animation),
                child: ScaleTransition(scale: animation, child: child),
              ),
              child: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                key: ValueKey<bool>(isDark),
                color: isDark
                    ? AppThemeColors.goldSoft
                    : const Color(0xFF176B55),
                size: 23,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MoreFeature {
  const _MoreFeature({
    required this.title,
    required this.subtitle,
    required this.iconPath,
    required this.accentColor,
    required this.destinationPage,
  });

  final String title;
  final String subtitle;
  final String iconPath;
  final Color accentColor;
  final Widget destinationPage;
}
