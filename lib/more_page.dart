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
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Expanded(child: _FajrAlarmShortcut()),
        const SizedBox(width: 12),
        const _ThemeRevealButton(),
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
        childAspectRatio: 0.88,
      ),
      itemCount: features.length,
      itemBuilder: (context, index) => _buildGridItem(context, features[index]),
    );
  }

  Widget _buildGridItem(BuildContext context, _MoreFeature feature) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = feature.accentColor;

    // لون خلفية مميز ومستقل عن خلفية الشاشة البيضاء في اللايت مود
    final cardBgColor = isDark
        ? AppThemeColors.darkSurface
        : Color.lerp(const Color(0xFFFFFFFF), accent, 0.045)!;

    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : accent.withValues(alpha: 0.22);

    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.32)
        : accent.withValues(alpha: 0.12);

    return Container(
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: isDark ? 16 : 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(builder: (context) => feature.destinationPage),
            );
          },
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ── Medallion Icon ──
                Container(
                  width: 70,
                  height: 70,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDark
                        ? accent.withValues(alpha: 0.18)
                        : accent.withValues(alpha: 0.12),
                    border: Border.all(
                      color: accent.withValues(alpha: isDark ? 0.30 : 0.20),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(11),
                    child: Image.asset(feature.iconPath, fit: BoxFit.contain),
                  ),
                ),
                const SizedBox(height: 10),
                // ── Islamic ornament divider ──
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 18,
                      height: 1,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            accent.withValues(alpha: 0.0),
                            accent.withValues(alpha: 0.30),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                    Container(
                      width: 18,
                      height: 1,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            accent.withValues(alpha: 0.30),
                            accent.withValues(alpha: 0.0),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // ── Title ──
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    feature.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? _brighten(accent) : accent,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                      fontFamily: 'NotoSansArabic',
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                // ── Subtitle ──
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    feature.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark
                          ? AppThemeColors.darkMuted
                          : const Color(0xFF5A6661),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      height: 1.2,
                      fontFamily: 'NotoSansArabic',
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

  static Color _brighten(Color color) {
    return Color.lerp(color, Colors.white, 0.24)!;
  }
}

class _FajrAlarmShortcut extends StatelessWidget {
  const _FajrAlarmShortcut();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(
          context,
          rootNavigator: true,
        ).push(MaterialPageRoute(builder: (_) => const FajrAlarmScreen())),
        child: Ink(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: isDark
                ? Color.fromARGB(255, 35, 120, 194).withValues(alpha: 0.16)
                : const Color(0xFFEAF5F0),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Color.fromARGB(
                255,
                35,
                120,
                194,
              ).withValues(alpha: isDark ? 0.38 : 0.24),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color.fromARGB(
                    255,
                    35,
                    120,
                    194,
                  ).withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Image.asset('assets/icons_2/fasting_4224429.png'),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'منبّه الفجر',
                  style: TextStyle(
                    color: AppThemeColors.text(isDark),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: Color.fromARGB(255, 35, 120, 194),
                size: 22,
              ),
            ],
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
