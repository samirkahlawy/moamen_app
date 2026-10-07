import 'package:flutter/material.dart';
import 'package:moamen_app/about_app_screen.dart';
import 'package:moamen_app/app_theme.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'المزيد',
                style: TextStyle(
                  color: AppThemeColors.text(isDark),
                  fontSize: 19,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'خدمات ومميزات إضافية',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppThemeColors.muted(isDark),
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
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
        accentColor: const Color(0xFF1E8B6F),
        destinationPage: const ReflectionsScreen(),
      ),
      _MoreFeature(
        title: 'تعرف على نبيك ﷺ',
        subtitle: 'شرح مختصر لحياته ﷺ',
        iconPath: 'assets/icons/image copy 3.png',
        accentColor: const Color(0xFF4B7FD5),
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
        accentColor: const Color(0xFF7A5CC8),
        destinationPage: const ForgottenSunnahsScreen(),
      ),
      _MoreFeature(
        title: 'عن التطبيق',
        subtitle: 'معلومات عن التطبيق',
        iconPath: 'assets/icons/image copy 6.png',
        accentColor: const Color(0xFF8E239A),
        destinationPage: const AboutAppScreen(),
      ),
      _MoreFeature(
        title: 'الإعدادات',
        subtitle: 'تنبيهات الصيام والصلوات',
        iconPath: 'assets/icons/setings.png',
        accentColor: const Color.fromARGB(255, 30, 72, 114),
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
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                      fontFamily: 'Cairo',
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
                      fontFamily: 'Cairo',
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

class _ThemeRevealButton extends StatelessWidget {
  const _ThemeRevealButton();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async {
          final box = context.findRenderObject() as RenderBox?;
          final origin =
              box?.localToGlobal(box.size.center(Offset.zero)) ??
              MediaQuery.sizeOf(context).center(Offset.zero);
          await AppThemeController.toggleWithReveal(context, origin: origin);
        },
        child: Ink(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF142725) : Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: (isDark ? AppThemeColors.gold : AppThemeColors.emerald)
                  .withValues(alpha: isDark ? 0.34 : 0.26),
            ),
            boxShadow: [
              BoxShadow(
                color: (isDark ? Colors.black : AppThemeColors.emerald)
                    .withValues(alpha: isDark ? 0.28 : 0.08),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              key: ValueKey<bool>(isDark),
              color: isDark
                  ? AppThemeColors.goldSoft
                  : const Color.fromARGB(255, 22, 62, 108),
              size: 18,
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
