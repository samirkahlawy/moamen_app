import 'dart:async';

import 'package:flutter/material.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/AzanScreen.dart';
import 'package:moamen_app/AzkarScreen.dart';
import 'package:moamen_app/HadithScreen..dart';
import 'package:moamen_app/hijri_calendar_screen.dart';
import 'package:moamen_app/islamic_books_library_screen.dart';
import 'package:moamen_app/MosquesScreen.dart';
import 'package:moamen_app/QuranScreen.dart';
import 'package:moamen_app/StoriesScreen.dart';
import 'package:moamen_app/location_allow.dart';
import 'package:moamen_app/moton.dart';
import 'package:moamen_app/prayer_times_service.dart';
import 'package:moamen_app/sebha.dart';
import 'package:moamen_app/asmaa_allah.dart';
import 'QiblaScreen.dart';

class QuranAppUI extends StatelessWidget {
  const QuranAppUI({super.key});

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.rtl,
      child: HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // الألوان الأساسية
  final Color primaryGreen = const Color(0xFF1E8B6F);
  final Color cardWhite = Colors.white;
  DailyPrayerTimes? _dailyPrayerTimes;
  bool _isLoadingPrayerTimes = true;
  Timer? _prayerTimesTimer;

  @override
  void initState() {
    super.initState();
    final cachedTimes = PrayerTimesService.getCachedToday();
    if (cachedTimes != null) {
      _dailyPrayerTimes = cachedTimes;
      _isLoadingPrayerTimes = false;
    }
    _loadPrayerTimes();
    _prayerTimesTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _checkPrayerTransition(),
    );
  }

  @override
  void dispose() {
    _prayerTimesTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadPrayerTimes() async {
    final prayerTimes = await PrayerTimesService.loadToday();
    if (!mounted) return;

    setState(() {
      _dailyPrayerTimes = prayerTimes;
      _isLoadingPrayerTimes = false;
    });
  }

  void _checkPrayerTransition() {
    final currentPrayerTimes = _dailyPrayerTimes;
    if (!mounted || currentPrayerTimes == null) return;

    final updated = PrayerTimesService.buildForLocation(
      currentPrayerTimes.location,
      now: DateTime.now(),
    );
    if (updated.nextPrayer.type != currentPrayerTimes.nextPrayer.type) {
      setState(() {
        _dailyPrayerTimes = updated;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final skyTheme = _skyThemeFor(_dailyPrayerTimes);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? AppThemeColors.darkBackground
          : skyTheme.pageBackground,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + 24,
        ),
        child: Column(
          children: [
            // الجزء العلوي (الهيدر + بطاقة الصلاة)
            Stack(
              clipBehavior: Clip.none,
              children: [
                const SizedBox(height: 525, width: double.infinity),
                // الخلفية الخضراء بحافة مستقيمة وحواف سفلية دائرية
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(42),
                    bottomRight: Radius.circular(42),
                  ),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    height: 540,
                    decoration: BoxDecoration(
                      // تدرج لوني من الأخضر الفاتح للأخضر الغامق
                      gradient: LinearGradient(
                        colors: skyTheme.gradientColors,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: AnimatedAlign(
                            duration: const Duration(milliseconds: 700),
                            curve: Curves.easeOutCubic,
                            alignment: skyTheme.glowAlignment,
                            child: Container(
                              width: 210,
                              height: 210,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    skyTheme.glowColor.withValues(alpha: 0.42),
                                    skyTheme.glowColor.withValues(alpha: 0.14),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 96,
                          right: -42,
                          child: Container(
                            width: 128,
                            height: 128,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.10),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 48,
                          left: -58,
                          child: Container(
                            width: 168,
                            height: 168,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.055),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // زرار القرآن الدائري العائم في النص
                Positioned(
                  bottom: 47,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute(
                            builder: (context) => const AsmaaAllahApp(),
                          ),
                        );
                      },
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              skyTheme.accentColor,
                              skyTheme.gradientColors.last,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: Column(
                      children: [
                        const SizedBox(height: 10),
                        // الشريط العلوي (الإشعارات + التاريخ الهجري + الإعدادات)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // أيقونة الإشعارات مع النقطة الحمراء
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () {
                                  Navigator.of(
                                    context,
                                    rootNavigator: true,
                                  ).push(
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const HijriCalendarScreen(),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(14),
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Icon(
                                    Icons.calendar_month_rounded,
                                    color: Colors.white.withValues(alpha: 0.9),
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                            // التاريخ الهجري
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () {
                                  Navigator.of(
                                    context,
                                    rootNavigator: true,
                                  ).push(
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          const HijriCalendarScreen(),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    PrayerTimesService.hijriDateText(
                                      DateTime.now(),
                                    ),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'السلام عليك',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.78,
                                      ),
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                ],
                              ),
                            ),
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.18),
                                ),
                              ),
                              child: Icon(
                                skyTheme.icon,
                                color: Colors.white,
                                size: 23,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // مواقيت الصلاة مباشرة على الخلفية الخضراء
                        _buildPrayerTimesCard(context, skyTheme),
                        const SizedBox(height: 22),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            Transform.translate(
              offset: const Offset(0, -34),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader(
                      'الخدمات',
                      'كل ما تحتاجه في مكان واحد',
                      skyTheme,
                    ),
                    const SizedBox(height: 14),
                    _buildFeaturesGrid(context),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    String subtitle,
    _HomeSkyTheme skyTheme,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = AppThemeColors.text(isDark);
    final mutedColor = AppThemeColors.muted(isDark);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: textColor,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppThemeColors.surface(isDark),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: skyTheme.accentColor.withValues(alpha: 0.26),
            ),
            boxShadow: [
              BoxShadow(
                color: AppThemeColors.shadow(isDark),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Icon(
            Icons.grid_view_rounded,
            color: skyTheme.accentColor,
            size: 18,
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturesGrid(BuildContext context) {
    final features = [
      _HomeFeature(
        title: 'المصحف',
        subtitle: 'قراءة القرآن الكريم',
        iconPath: 'assets/icons/image copy 17.png',
        accentColor: const Color.fromARGB(255, 128, 98, 55),
        destinationPage: const QuranScreen(),
      ),
      _HomeFeature(
        title: 'الأذان',
        subtitle: 'مواقيت الصلاة',
        iconPath: 'assets/icons/salah.png',
        accentColor: const Color.fromARGB(255, 222, 145, 0),
        destinationPage: const PrayerApp(),
      ),
      _HomeFeature(
        title: 'الأدعية والأذكار',
        subtitle: 'حصن المسلم',
        iconPath: 'assets/icons/Azkar.png',
        accentColor: const Color(0xFF4B7FD5),
        destinationPage: const AthkarApp(),
      ),

      _HomeFeature(
        title: 'قصص الأنبياء',
        subtitle: 'قصص وعبر',
        iconPath: 'assets/icons/kesas.png',
        accentColor: const Color(0xFFB96A3E),
        destinationPage: const StoriesScreen(),
      ),
      _HomeFeature(
        title: 'أحاديث الرسول',
        subtitle: 'أحاديث نبوية شريفة',
        iconPath: 'assets/icons/hadis.png',
        accentColor: const Color(0xFF7A5CC8),
        destinationPage: IslamicLibraryScreen(),
      ),
      _HomeFeature(
        title: 'المساجد',
        subtitle: 'أقرب المساجد',
        iconPath: 'assets/icons/masged.png',
        accentColor: const Color(0xFF148E82),
        destinationPage: const MosqueApp(),
      ),
      _HomeFeature(
        title: 'المكتبة الإسلامية',
        subtitle: 'المزيد من الكتب',
        iconPath: 'assets/icons/maktaba.png',
        accentColor: const Color.fromARGB(255, 142, 35, 154),
        destinationPage: IslamicBooksLibraryScreen(),
      ),
      _HomeFeature(
        title: 'المسبحة',
        subtitle: 'عداد التسبيح',
        iconPath: 'assets/icons/sebha.png',
        accentColor: const Color(0xFF9A7A23),
        destinationPage: const TasbihApp(),
      ),
      _HomeFeature(
        title: 'اتجاه القبلة',
        subtitle: 'لتحديد اتجاه القبلة',
        iconPath: 'assets/icons/kebla.png',
        accentColor: const Color(0xFF2F6EAD),
        destinationPage: const QiblaScreen(),
      ),
      _HomeFeature(
        title: 'متون إسلامية',
        subtitle: 'متن الشاطبية و غيرها',
        iconPath: 'assets/icons/image copy 7.png',
        accentColor: const Color(0xFFB96A3E),
        destinationPage: const MotonScreen(),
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
      itemBuilder: (context, index) {
        final feature = features[index];

        return _buildGridItem(context, feature, index);
      },
    );
  }

  // ويدجت أوقات الصلاة - تعرض مباشرة على الخلفية الخضراء
  Widget _buildPrayerTimesCard(BuildContext context, _HomeSkyTheme skyTheme) {
    if (_isLoadingPrayerTimes) {
      return _buildPrayerTimesLoading(skyTheme);
    }

    final prayerTimes = _dailyPrayerTimes;
    if (prayerTimes == null) {
      return _buildMissingLocationCard(context);
    }

    return _buildPrayerTimesContent(prayerTimes, skyTheme);
  }

  Widget _buildPrayerTimesLoading(_HomeSkyTheme skyTheme) {
    return Container(
      width: double.infinity,
      height: 350,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: skyTheme.isDark ? 0.095 : 0.12),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: skyTheme.isDark ? 0.20 : 0.10,
            ),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                color: skyTheme.accentColor,
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'جاري حساب مواقيت الصلاة...',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMissingLocationCard(BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.location_off_outlined, color: Colors.white, size: 34),
        const SizedBox(height: 12),
        const Text(
          'حدد موقعك لعرض مواقيت الصلاة',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'سنستخدم الموقع مرة واحدة ونحفظه لحساب الأوقات تلقائيا',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.82),
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: () async {
            await Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(
                builder: (context) => const LocationAllowScreen(),
              ),
            );
            _loadPrayerTimes();
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: const BorderSide(color: Colors.white),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          icon: const Icon(Icons.location_on_outlined, size: 18),
          label: const Text('تحديد الموقع'),
        ),
      ],
    );
  }

  Widget _buildPrayerTimesContent(
    DailyPrayerTimes prayerTimes,
    _HomeSkyTheme skyTheme,
  ) {
    final nextPrayer = prayerTimes.nextPrayer;

    return _TappableCard(
      onTap: () {
        Navigator.of(
          context,
          rootNavigator: true,
        ).push(MaterialPageRoute(builder: (context) => const PrayerApp()));
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: skyTheme.isDark ? 0.095 : 0.12),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: skyTheme.isDark ? 0.20 : 0.10,
              ),
              blurRadius: 30,
              offset: const Offset(0, 16),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              'الصلاة القادمة',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.76),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 7),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  nextPrayer.nameAr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: skyTheme.accentColor.withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Icon(
                    _iconForPrayer(nextPrayer.type),
                    color: Colors.white,
                    size: 21,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              PrayerTimesService.formatTime(nextPrayer.time),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 52,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
            const SizedBox(height: 12),
            _LivePrayerCountdownWidget(
              initialPrayerTimes: prayerTimes,
              accentColor: skyTheme.accentColor,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.location_on_outlined,
                  color: Colors.white.withValues(alpha: 0.78),
                  size: 14,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    prayerTimes.location.displayAddress,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Divider(
              height: 1,
              color: Colors.white.withValues(alpha: 0.16),
              indent: 8,
              endIndent: 8,
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: prayerTimes.items.map((item) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _buildPrayerTimeItem(
                      item.nameAr,
                      PrayerTimesService.formatTime(item.time),
                      _iconForPrayer(item.type),
                      item.type == nextPrayer.type,
                      skyTheme,
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconForPrayer(PrayerTimeType type) {
    switch (type) {
      case PrayerTimeType.fajr:
        return Icons.cloud_outlined;
      case PrayerTimeType.sunrise:
        return Icons.wb_sunny_outlined;
      case PrayerTimeType.dhuhr:
        return Icons.wb_sunny_outlined;
      case PrayerTimeType.asr:
        return Icons.wb_cloudy_outlined;
      case PrayerTimeType.maghrib:
        return Icons.wb_twilight;
      case PrayerTimeType.isha:
        return Icons.nightlight_outlined;
    }
  }

  Widget _buildPrayerTimeItem(
    String name,
    String time,
    IconData icon,
    bool isActive,
    _HomeSkyTheme skyTheme,
  ) {
    return Container(
      width: 55,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: isActive
            ? skyTheme.accentColor.withValues(alpha: 0.28)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isActive
              ? skyTheme.accentColor.withValues(alpha: 0.55)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            size: 20,
            color: isActive
                ? Colors.white
                : Colors.white.withValues(alpha: 0.66),
          ),
          const SizedBox(height: 7),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
              color: isActive
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            time,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: isActive
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.86),
            ),
          ),
        ],
      ),
    );
  }

  // ويدجت العناصر المربعة
  Widget _buildGridItem(BuildContext context, _HomeFeature feature, int index) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark
        ? Color.lerp(feature.accentColor, Colors.white, 0.24)!
        : feature.accentColor.withValues(alpha: 0.95);

    // لون خلفية مميز ومستقل عن خلفية الشاشة البيضاء في اللايت مود
    final cardBgColor = isDark
        ? AppThemeColors.darkSurface
        : Color.lerp(const Color(0xFFFFFFFF), feature.accentColor, 0.045)!;

    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : feature.accentColor.withValues(alpha: 0.22);

    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.32)
        : feature.accentColor.withValues(alpha: 0.12);

    return Container(
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: borderColor,
          width: 1.2,
        ),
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
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: isDark
                        ? feature.accentColor.withValues(alpha: 0.18)
                        : feature.accentColor.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: feature.accentColor.withValues(
                        alpha: isDark ? 0.25 : 0.20,
                      ),
                      width: 1.0,
                    ),
                  ),
                  padding: const EdgeInsets.all(11),
                  child: Image.asset(feature.iconPath, fit: BoxFit.contain),
                ),
                const SizedBox(height: 10),
                Text(
                  feature.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  feature.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isDark
                        ? AppThemeColors.darkMuted
                        : const Color(0xFF5A6661),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  _HomeSkyTheme _skyThemeFor(DailyPrayerTimes? prayerTimes) {
    final now = prayerTimes?.date ?? DateTime.now();

    if (prayerTimes == null) {
      return _fallbackSkyTheme(now);
    }

    final fajr = prayerTimes.itemFor(PrayerTimeType.fajr).time;
    final sunrise = prayerTimes.itemFor(PrayerTimeType.sunrise).time;
    final asr = prayerTimes.itemFor(PrayerTimeType.asr).time;
    final maghrib = prayerTimes.itemFor(PrayerTimeType.maghrib).time;
    final isha = prayerTimes.itemFor(PrayerTimeType.isha).time;

    if (now.isBefore(fajr)) {
      return _HomeSkyTheme.preFajr();
    }

    if (_isBetween(now, fajr, sunrise)) {
      return _HomeSkyTheme.dawn(_progressBetween(now, fajr, sunrise));
    }

    if (_isBetween(now, asr, maghrib)) {
      return _HomeSkyTheme.asrToMaghrib(_progressBetween(now, asr, maghrib));
    }

    if (_isBetween(now, maghrib, isha)) {
      return _HomeSkyTheme.maghribToIsha(_progressBetween(now, maghrib, isha));
    }

    if (now.isAfter(isha) || now.isAtSameMomentAs(isha)) {
      return _HomeSkyTheme.isha();
    }

    return _HomeSkyTheme.day();
  }

  _HomeSkyTheme _fallbackSkyTheme(DateTime now) {
    final hour = now.hour + (now.minute / 60);

    if (hour >= 3.5 && hour < 5.8) {
      return _HomeSkyTheme.dawn(((hour - 3.5) / 2.3).clamp(0.0, 1.0));
    }
    if (hour >= 5.8 && hour < 15.25) return _HomeSkyTheme.day();
    if (hour >= 15.25 && hour < 18) {
      return _HomeSkyTheme.asrToMaghrib(
        ((hour - 15.25) / 2.75).clamp(0.0, 1.0),
      );
    }
    if (hour >= 18 && hour < 20) {
      return _HomeSkyTheme.maghribToIsha(((hour - 18) / 2.0).clamp(0.0, 1.0));
    }
    if (hour >= 20 || hour < 1.5) return _HomeSkyTheme.isha();

    return _HomeSkyTheme.preFajr();
  }

  bool _isBetween(DateTime value, DateTime start, DateTime end) {
    final startsNowOrEarlier =
        value.isAfter(start) || value.isAtSameMomentAs(start);
    return startsNowOrEarlier && value.isBefore(end);
  }

  double _progressBetween(DateTime value, DateTime start, DateTime end) {
    final totalSeconds = end.difference(start).inSeconds;
    if (totalSeconds <= 0) return 0;

    return (value.difference(start).inSeconds / totalSeconds)
        .clamp(0.0, 1.0)
        .toDouble();
  }
}

class _HomeFeature {
  const _HomeFeature({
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

class _HomeSkyTheme {
  const _HomeSkyTheme({
    required this.gradientColors,
    required this.accentColor,
    required this.glowColor,
    required this.pageBackground,
    required this.glowAlignment,
    required this.icon,
    required this.isDark,
  });

  final List<Color> gradientColors;
  final Color accentColor;
  final Color glowColor;
  final Color pageBackground;
  final Alignment glowAlignment;
  final IconData icon;
  final bool isDark;

  static _HomeSkyTheme day() {
    return const _HomeSkyTheme(
      gradientColors: [Color(0xFF1E8B6F), Color(0xFF14765E), Color(0xFF0D5B47)],
      accentColor: Color(0xFFCDA036),
      glowColor: Color(0xFFFFE7A8),
      pageBackground: Color(0xFFFFFFFF),
      glowAlignment: Alignment(0.82, -0.78),
      icon: Icons.wb_sunny_outlined,
      isDark: false,
    );
  }

  static _HomeSkyTheme asrToMaghrib(double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    return _HomeSkyTheme(
      gradientColors: [
        Color.lerp(const Color(0xFFE5A65D), const Color(0xFFE05C46), t)!,
        Color.lerp(const Color(0xFFC87B57), const Color(0xFF9E3D4C), t)!,
        Color.lerp(const Color(0xFF3B5D60), const Color(0xFF1D2D44), t)!,
      ],
      accentColor: Color.lerp(
        const Color(0xFFFFC85A),
        const Color(0xFFFF9A63),
        t,
      )!,
      glowColor: Color.lerp(
        const Color(0xFFFFCF6A),
        const Color(0xFFFF7048),
        t,
      )!,
      pageBackground: const Color(0xFFFFFFFF),
      glowAlignment: Alignment(-0.86 - 0.06 * t, 0.08 + 0.10 * t),
      icon: t < 0.5 ? Icons.wb_cloudy_outlined : Icons.wb_twilight,
      isDark: false,
    );
  }

  static _HomeSkyTheme maghribToIsha(double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    return _HomeSkyTheme(
      gradientColors: [
        Color.lerp(const Color(0xFFE05C46), const Color(0xFF1B2B42), t)!,
        Color.lerp(const Color(0xFF9E3D4C), const Color(0xFF102033), t)!,
        Color.lerp(const Color(0xFF1D2D44), const Color(0xFF07111F), t)!,
      ],
      accentColor: Color.lerp(
        const Color(0xFFFF9A63),
        const Color(0xFF9EC5FF),
        t,
      )!,
      glowColor: Color.lerp(
        const Color(0xFFFF7048),
        const Color(0xFF7EB1FF),
        t,
      )!,
      pageBackground: const Color(0xFFFFFFFF),
      glowAlignment: Alignment(-0.92 + 1.70 * t, 0.18 - 0.80 * t),
      icon: t < 0.5 ? Icons.wb_twilight : Icons.nightlight_outlined,
      isDark: t >= 0.5,
    );
  }

  static _HomeSkyTheme isha() {
    return const _HomeSkyTheme(
      gradientColors: [Color(0xFF1B2B42), Color(0xFF102033), Color(0xFF07111F)],
      accentColor: Color(0xFF9EC5FF),
      glowColor: Color(0xFF7EB1FF),
      pageBackground: Color(0xFFFFFFFF),
      glowAlignment: Alignment(0.78, -0.62),
      icon: Icons.nightlight_outlined,
      isDark: true,
    );
  }

  static _HomeSkyTheme preFajr() {
    return const _HomeSkyTheme(
      gradientColors: [Color(0xFF10152B), Color(0xFF0A1022), Color(0xFF030814)],
      accentColor: Color(0xFFB9C7FF),
      glowColor: Color(0xFF9BAEFF),
      pageBackground: Color(0xFFFFFFFF),
      glowAlignment: Alignment(0.80, -0.72),
      icon: Icons.cloud_outlined,
      isDark: true,
    );
  }

  static _HomeSkyTheme dawn(double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();

    return _HomeSkyTheme(
      gradientColors: [
        Color.lerp(const Color(0xFF10152B), const Color(0xFFCF714C), t)!,
        Color.lerp(const Color(0xFF132340), const Color(0xFFE69A55), t)!,
        Color.lerp(const Color(0xFF1A3F55), const Color(0xFF2C826D), t)!,
      ],
      accentColor: Color.lerp(
        const Color(0xFFB9C7FF),
        const Color(0xFFFFC56A),
        t,
      )!,
      glowColor: Color.lerp(
        const Color(0xFF9BAEFF),
        const Color(0xFFFFD08A),
        t,
      )!,
      pageBackground: const Color(0xFFFFFFFF),
      glowAlignment: Alignment(-0.72 + (t * 1.40), -0.02 - (t * 0.66)),
      icon: Icons.wb_twilight,
      isDark: t < 0.35,
    );
  }
}

class _TappableCard extends StatefulWidget {
  const _TappableCard({required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_TappableCard> createState() => _TappableCardState();
}

class _TappableCardState extends State<_TappableCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 60),
    reverseDuration: const Duration(milliseconds: 120),
    lowerBound: 0.0,
    upperBound: 0.015,
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) {
        _ctrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.reverse(),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) =>
            Transform.scale(scale: 1.0 - _ctrl.value, child: child),
        child: widget.child,
      ),
    );
  }
}

class _LivePrayerCountdownWidget extends StatefulWidget {
  final DailyPrayerTimes initialPrayerTimes;
  final Color accentColor;

  const _LivePrayerCountdownWidget({
    required this.initialPrayerTimes,
    required this.accentColor,
  });

  @override
  State<_LivePrayerCountdownWidget> createState() =>
      _LivePrayerCountdownWidgetState();
}

class _LivePrayerCountdownWidgetState
    extends State<_LivePrayerCountdownWidget> {
  Timer? _timer;
  late DailyPrayerTimes _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initialPrayerTimes;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _current = PrayerTimesService.buildForLocation(
          _current.location,
          now: DateTime.now(),
        );
      });
    });
  }

  @override
  void didUpdateWidget(covariant _LivePrayerCountdownWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialPrayerTimes != widget.initialPrayerTimes) {
      _current = widget.initialPrayerTimes;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            'الموعد التالي بعد ${PrayerTimesService.formatDurationClock(_current.remainingToNext)}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            minHeight: 5,
            value: _current.progressToNext,
            backgroundColor: Colors.white.withValues(alpha: 0.13),
            valueColor: AlwaysStoppedAnimation<Color>(
              widget.accentColor.withValues(alpha: 0.95),
            ),
          ),
        ),
      ],
    );
  }
}

