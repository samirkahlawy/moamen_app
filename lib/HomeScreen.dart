import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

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
import 'package:moamen_app/widget_update_service.dart';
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

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  // الألوان الأساسية
  final Color primaryGreen = const Color(0xFF1E8B6F);
  final Color cardWhite = Colors.white;
  DailyPrayerTimes? _dailyPrayerTimes;
  bool _isLoadingPrayerTimes = true;
  Timer? _prayerTimesTimer;
  Timer? _exactTransitionTimer;
  bool _isTabVisible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final cachedTimes = PrayerTimesService.getCachedToday();
    if (cachedTimes != null) {
      _dailyPrayerTimes = cachedTimes;
      _isLoadingPrayerTimes = false;
      _scheduleExactTransitionTimer(cachedTimes);
    }
    _loadPrayerTimes();
    _prayerTimesTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _syncPrayerTimesAndTheme(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _prayerTimesTimer?.cancel();
    _exactTransitionTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.of(context);
    if (visible == _isTabVisible) return;
    _isTabVisible = visible;
    // رجع للتاب: سينك واحد فوراً بدل ما نستنى التايمر الجاي (٣٠ ثانية).
    if (visible && _dailyPrayerTimes != null) _syncPrayerTimesAndTheme();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_dailyPrayerTimes == null) {
        _loadPrayerTimes();
      } else {
        _syncPrayerTimesAndTheme();
      }
    }
  }

  Future<void> _loadPrayerTimes() async {
    final prayerTimes = await PrayerTimesService.loadToday();
    if (!mounted) return;

    setState(() {
      _dailyPrayerTimes = prayerTimes;
      _isLoadingPrayerTimes = false;
    });
    _scheduleExactTransitionTimer(prayerTimes);
  }

  void _scheduleExactTransitionTimer(DailyPrayerTimes? prayerTimes) {
    _exactTransitionTimer?.cancel();
    if (prayerTimes == null) return;

    final delay =
        prayerTimes.nextPrayer.time.difference(DateTime.now()) +
        const Duration(milliseconds: 250);
    final safeDelay = delay.isNegative
        ? const Duration(milliseconds: 250)
        : delay;

    _exactTransitionTimer = Timer(safeDelay, () {
      if (!mounted) return;
      _syncPrayerTimesAndTheme();
    });
  }

  void _syncPrayerTimesAndTheme() {
    // التاب مخفي: مفيش داعي نعيد الحساب ونبني الشاشة كلها.
    if (!_isTabVisible) return;
    final currentPrayerTimes = _dailyPrayerTimes;
    if (!mounted || currentPrayerTimes == null) return;

    final updated = PrayerTimesService.buildForLocation(
      currentPrayerTimes.location,
      now: DateTime.now(),
    );
    final prayerChanged =
        updated.nextPrayer.type != currentPrayerTimes.nextPrayer.type ||
        updated.nextPrayer.time != currentPrayerTimes.nextPrayer.time ||
        updated.date.day != currentPrayerTimes.date.day;

    setState(() {
      _dailyPrayerTimes = updated;
    });

    if (prayerChanged) {
      _scheduleExactTransitionTimer(updated);
      unawaited(WidgetUpdateService.updateWidgets());
    }
  }

  @override
  Widget build(BuildContext context) {
    final skyTheme = _skyThemeFor(_dailyPrayerTimes);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      // Keep the shared area behind the floating glass bar transparent.
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Expanded(
            child: ColoredBox(
              color: isDark
                  ? AppThemeColors.darkBackground
                  : skyTheme.pageBackground,
              child: SingleChildScrollView(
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
                      // تدرج السماء الواقعي من الأعلى للأفق
                      gradient: LinearGradient(
                        colors: skyTheme.gradientColors,
                        stops: const [0.0, 0.55, 1.0],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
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
                              width: 240,
                              height: 240,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    skyTheme.glowColor.withValues(alpha: 0.48),
                                    skyTheme.glowColor.withValues(alpha: 0.16),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 165,
                          left: -30,
                          child: Container(
                            width: 190,
                            height: 190,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  skyTheme.accentColor.withValues(alpha: 0.24),
                                  skyTheme.accentColor.withValues(alpha: 0.06),
                                  Colors.transparent,
                                ],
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
                                color: Colors.white.withValues(alpha: 0.12),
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
                              color: Colors.white.withValues(alpha: 0.07),
                            ),
                          ),
                        ),
                      ],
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
                                    'السلام عليكم',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.78,
                                      ),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                ],
                              ),
                            ),
                            
                          ],
                        ),
                        const SizedBox(height: 25),
                        // مواقيت الصلاة مباشرة على الخلفية الخضراء
                        _buildPrayerTimesCard(context, skyTheme),
                        
                      ],
                    ),
                  ),
                ),
                // زرار المعين العائم في المنتصف تماماً على الحد الفاصل
                Positioned(
                  top: 540 - 30,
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
                      child: SizedBox(
                        width: 60,
                        height: 60,
                        child: Center(
                          child: Transform.rotate(
                            angle: math.pi / 4,
                            child: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    skyTheme.accentColor,
                                    skyTheme.gradientColors[1],
                                    skyTheme.gradientColors.first,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.42),
                                  width: 1.3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: skyTheme.accentColor.withValues(
                                      alpha: 0.25,
                                    ),
                                    blurRadius: 14,
                                    offset: const Offset(0, 2),
                                  ),
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.28),
                                    blurRadius: 12,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Transform.rotate(
                                  angle: -math.pi / 4,
                                  child: const Icon(
                                    Icons.auto_awesome_rounded,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20.0, 0.0, 20.0, 0.0),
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
          ],
        ),
          ),
        ),
      ),
      SizedBox(height: 88 + bottomInset),
    ],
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
                  fontWeight: FontWeight.w500,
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
                  fontWeight: FontWeight.w500,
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
              color: (isDark
                      ? skyTheme.accentColor
                      : skyTheme.gradientColors.first)
                  .withValues(alpha: 0.26),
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
            color: isDark ? skyTheme.accentColor : skyTheme.gradientColors.first,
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

  Widget _buildGlassPrayerCard({
    required _HomeSkyTheme skyTheme,
    required Widget child,
    double? height,
  }) {
    final borderRadius = BorderRadius.circular(30);
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: skyTheme.isDark ? 0.24 : 0.14,
            ),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(alpha: skyTheme.isDark ? 0.15 : 0.20),
                  Colors.white.withValues(alpha: skyTheme.isDark ? 0.04 : 0.06),
                  Colors.white.withValues(alpha: skyTheme.isDark ? 0.09 : 0.12),
                ],
                stops: const [0.0, 0.52, 1.0],
              ),
              border: Border.all(
                color: Colors.white.withValues(
                  alpha: skyTheme.isDark ? 0.22 : 0.30,
                ),
                width: 1.1,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _buildPrayerTimesLoading(_HomeSkyTheme skyTheme) {
    return _buildGlassPrayerCard(
      skyTheme: skyTheme,
      height: 350,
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
            fontWeight: FontWeight.w600,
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
    final nextPrayerColor = _colorForPrayer(nextPrayer.type);

    return _TappableCard(
      onTap: () {
        Navigator.of(
          context,
          rootNavigator: true,
        ).push(MaterialPageRoute(builder: (context) => const PrayerApp()));
      },
      child: _buildGlassPrayerCard(
        skyTheme: skyTheme,
        child: Column(
          children: [
            Text(
              'الصلاة القادمة',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.78),
                fontSize: 13,
                fontWeight: FontWeight.w600,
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
                    fontSize: 27,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        nextPrayerColor.withValues(alpha: 0.36),
                        Colors.white.withValues(alpha: 0.12),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: nextPrayerColor.withValues(alpha: 0.65),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: nextPrayerColor.withValues(alpha: 0.25),
                        blurRadius: 12,
                      ),
                    ],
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
                fontWeight: FontWeight.w500,
                height: 1,
              ),
            ),
            const SizedBox(height: 12),
            _LivePrayerCountdownWidget(
              initialPrayerTimes: prayerTimes,
              accentColor: nextPrayerColor,
              onPrayerTransition: _syncPrayerTimesAndTheme,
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
              color: Colors.white.withValues(alpha: 0.18),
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
                      _colorForPrayer(item.type),
                      item.type == nextPrayer.type,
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

  Color _colorForPrayer(PrayerTimeType type) {
    switch (type) {
      case PrayerTimeType.fajr:
        // زرقة الفجر الهادئة قبل الشروق
        return const Color(0xFF7FA8FF);
      case PrayerTimeType.sunrise:
        // شفق الشروق الدافئ المائل للخوخي
        return const Color(0xFFFF9671);
      case PrayerTimeType.dhuhr:
        // صفاء سماء الظهيرة السماوي
        return const Color(0xFF5AC8FA);
      case PrayerTimeType.asr:
        // ضوء العصر الكهرماني الدافئ
        return const Color(0xFFEF9A53);
      case PrayerTimeType.maghrib:
        // حمرة الغروب عند الأفق
        return const Color(0xFFFF6B6B);
      case PrayerTimeType.isha:
        // زرقة الليل الهادئة وضوء القمر
        return const Color(0xFF8E9EFF);
    }
  }

  Widget _buildPrayerTimeItem(
    String name,
    String time,
    IconData icon,
    Color prayerColor,
    bool isActive,
  ) {
    final borderRadius = BorderRadius.circular(18);
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: 55,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isActive
                  ? [
                      prayerColor.withValues(alpha: 0.34),
                      prayerColor.withValues(alpha: 0.14),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.12),
                      Colors.white.withValues(alpha: 0.03),
                    ],
            ),
            border: Border.all(
              color: isActive
                  ? prayerColor.withValues(alpha: 0.78)
                  : Colors.white.withValues(alpha: 0.16),
              width: isActive ? 1.2 : 0.9,
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: prayerColor.withValues(alpha: 0.22),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 20,
                color: isActive
                    ? Colors.white
                    : prayerColor.withValues(alpha: 0.92),
              ),
              const SizedBox(height: 7),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isActive
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.78),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                time,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: isActive
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.90),
                ),
              ),
            ],
          ),
        ),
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
                    fontWeight: FontWeight.w600,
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
    final dhuhr = prayerTimes.itemFor(PrayerTimeType.dhuhr).time;
    final asr = prayerTimes.itemFor(PrayerTimeType.asr).time;
    final maghrib = prayerTimes.itemFor(PrayerTimeType.maghrib).time;
    final isha = prayerTimes.itemFor(PrayerTimeType.isha).time;

    if (now.isBefore(fajr)) {
      return _HomeSkyTheme.preFajr();
    }

    if (_isBetween(now, fajr, sunrise)) {
      return _HomeSkyTheme.dawn(_progressBetween(now, fajr, sunrise));
    }

    if (_isBetween(now, sunrise, dhuhr)) {
      return _HomeSkyTheme.morning(_progressBetween(now, sunrise, dhuhr));
    }

    if (_isBetween(now, dhuhr, asr)) {
      return _HomeSkyTheme.midday(_progressBetween(now, dhuhr, asr));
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

    return _HomeSkyTheme.midday(0.5);
  }

  _HomeSkyTheme _fallbackSkyTheme(DateTime now) {
    final hour = now.hour + (now.minute / 60);

    if (hour >= 4.0 && hour < 6.0) {
      return _HomeSkyTheme.dawn(((hour - 4.0) / 2.0).clamp(0.0, 1.0));
    }
    if (hour >= 6.0 && hour < 12.0) {
      return _HomeSkyTheme.morning(((hour - 6.0) / 6.0).clamp(0.0, 1.0));
    }
    if (hour >= 12.0 && hour < 15.25) {
      return _HomeSkyTheme.midday(((hour - 12.0) / 3.25).clamp(0.0, 1.0));
    }
    if (hour >= 15.25 && hour < 18.0) {
      return _HomeSkyTheme.asrToMaghrib(
        ((hour - 15.25) / 2.75).clamp(0.0, 1.0),
      );
    }
    if (hour >= 18.0 && hour < 19.75) {
      return _HomeSkyTheme.maghribToIsha(
        ((hour - 18.0) / 1.75).clamp(0.0, 1.0),
      );
    }
    if (hour >= 19.75 || hour < 1.5) return _HomeSkyTheme.isha();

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

  /// الصباح (من الشروق إلى الظهر): سماء صافية منعشة تميل للدفء عند الأفق
  static _HomeSkyTheme morning(double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    return _HomeSkyTheme(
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
    );
  }

  /// الظهيرة (من الظهر إلى العصر): سماء زرقاء صافية وإضاءة نهارية واضحة
  static _HomeSkyTheme midday(double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    return _HomeSkyTheme(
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
    );
  }

  /// العصر إلى المغرب: انتقال واقعي من ضوء العصر الدافئ إلى شفق الغروب
  static _HomeSkyTheme asrToMaghrib(double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    return _HomeSkyTheme(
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
    );
  }

  /// المغرب إلى العشاء: تلاشي الشفق نحو سماء الليل الهادئة
  static _HomeSkyTheme maghribToIsha(double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    return _HomeSkyTheme(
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
    );
  }

  /// العشاء والليل: زرقة السماء الليلية وضوء القمر الهادئ
  static _HomeSkyTheme isha() {
    return const _HomeSkyTheme(
      gradientColors: [Color(0xFF081126), Color(0xFF0F1E3D), Color(0xFF192E54)],
      accentColor: Color(0xFF8E9EFF),
      glowColor: Color(0xFF9EC0FF),
      pageBackground: Color(0xFFE8ECF2),
      glowAlignment: Alignment(0.78, -0.64),
      icon: Icons.nightlight_outlined,
      isDark: true,
    );
  }

  /// الثلث الأخير من الليل (السحر قبل الفجر): سكون عميق داكن
  static _HomeSkyTheme preFajr() {
    return const _HomeSkyTheme(
      gradientColors: [Color(0xFF050A18), Color(0xFF0A132B), Color(0xFF122042)],
      accentColor: Color(0xFF9CB4FF),
      glowColor: Color(0xFF7D9BFF),
      pageBackground: Color(0xFFE8ECF2),
      glowAlignment: Alignment(0.80, -0.72),
      icon: Icons.cloud_outlined,
      isDark: true,
    );
  }

  /// الفجر إلى الشروق: تدرج السماء من الغبش الأزرق إلى نور الصبح الدافئ عند الأفق
  static _HomeSkyTheme dawn(double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();

    return _HomeSkyTheme(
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
  final VoidCallback? onPrayerTransition;

  const _LivePrayerCountdownWidget({
    required this.initialPrayerTimes,
    required this.accentColor,
    this.onPrayerTransition,
  });

  @override
  State<_LivePrayerCountdownWidget> createState() =>
      _LivePrayerCountdownWidgetState();
}

class _LivePrayerCountdownWidgetState
    extends State<_LivePrayerCountdownWidget> {
  Timer? _timer;
  late DailyPrayerTimes _current;

  // القيمتين دول بس اللي بيتغيروا كل ثانية، فبيتبني اللي بيعرضهم بس.
  final ValueNotifier<Duration> _remaining = ValueNotifier<Duration>(
    Duration.zero,
  );
  final ValueNotifier<double> _progress = ValueNotifier<double>(0);

  bool _isVisibleTab = true;

  @override
  void initState() {
    super.initState();
    _applyTimes(widget.initialPrayerTimes);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // التاب المخفي مش معروض، فمفيش داعي نحدّث عدّاده كل ثانية.
    _isVisibleTab = TickerMode.of(context);
  }

  void _applyTimes(DailyPrayerTimes times) {
    _current = times;
    _remaining.value = times.remainingToNext;
    _progress.value = times.progressToNext;
  }

  void _tick() {
    if (!mounted || !_isVisibleTab) return;

    // تحديث رخيص: من غير إعادة حساب مواقيت الصلاة، ومن غير بناء الشجرة كلها.
    final updated = PrayerTimesService.refresh(_current);
    final transitioned =
        updated.nextPrayer.type != _current.nextPrayer.type ||
        updated.nextPrayer.time != _current.nextPrayer.time;

    if (transitioned) {
      setState(() => _applyTimes(updated));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onPrayerTransition?.call();
      });
      return;
    }

    _current = updated;
    _remaining.value = updated.remainingToNext;
    _progress.value = updated.progressToNext;
  }

  @override
  void didUpdateWidget(covariant _LivePrayerCountdownWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialPrayerTimes != widget.initialPrayerTimes) {
      _current = widget.initialPrayerTimes;
      // تأجيل تحديث القيم لبعد الفريم: مينفعش نبعت تغيير وقت البناء.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyTimes(widget.initialPrayerTimes);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _remaining.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.18),
                    Colors.white.withValues(alpha: 0.06),
                  ],
                ),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.24),
                  width: 0.9,
                ),
              ),
              child: ValueListenableBuilder<Duration>(
                valueListenable: _remaining,
                builder: (context, remaining, _) {
                  return Text(
                    'الموعد التالي بعد ${PrayerTimesService.formatDurationClock(remaining)}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.94),
                      fontSize: 13.4,
                      fontWeight: FontWeight.w500,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: ValueListenableBuilder<double>(
            valueListenable: _progress,
            builder: (context, progress, _) {
              return LinearProgressIndicator(
                minHeight: 5,
                value: progress,
                backgroundColor: Colors.white.withValues(alpha: 0.14),
                valueColor: AlwaysStoppedAnimation<Color>(
                  widget.accentColor.withValues(alpha: 0.95),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}


