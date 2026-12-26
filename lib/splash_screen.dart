import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moamen_app/MainNavigationScreen.dart';
import 'package:moamen_app/azan_scheduler_service.dart';
import 'package:moamen_app/fajr_alarm_service.dart';
import 'package:moamen_app/location_allow.dart';
import 'package:moamen_app/prayer_times_service.dart';
import 'package:moamen_app/settings.dart';
import 'package:moamen_app/widget_update_service.dart';

class IslamicSplashScreen extends StatefulWidget {
  const IslamicSplashScreen({super.key});

  @override
  State<IslamicSplashScreen> createState() => _IslamicSplashScreenState();
}

class _IslamicSplashScreenState extends State<IslamicSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _logoScale;
  late final Animation<Offset> _contentSlide;

  String _loadingText = 'جاري تهيئة التطبيق...';
  bool _navigated = false;
  bool _precached = false;

  static const Duration _minSplashDuration = Duration(milliseconds: 950);

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.72, curve: Curves.easeOutCubic),
    );

    _logoScale = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.85, curve: Curves.easeOutCubic),
      ),
    );

    _contentSlide =
        Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.12, 1.0, curve: Curves.easeOutCubic),
          ),
        );

    _controller.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeAppSmoothly();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      precacheImage(const AssetImage('assets/images/moamen.png'), context);
    }
  }

  Future<void> _initializeAppSmoothly() async {
    final splashTimer = Future<void>.delayed(_minSplashDuration);
    final readyForHome = Completer<void>();

    unawaited(_runStartupWork(readyForHome));

    await Future.wait<void>([splashTimer, readyForHome.future]);
    if (!mounted) return;
    await _goToHomeSmoothly();
  }

  Future<void> _runStartupWork(Completer<void> readyForHome) async {
    try {
      _setLoadingText('تهيئة مواقيت الأذان...');
      await AzanSchedulerService.initialize();

      _setLoadingText('تجهيز مواقيت الصلاة...');
      await PrayerTimesService.loadToday();
    } catch (error, stackTrace) {
      debugPrint('[startup] essential init failed: $error\n$stackTrace');
    } finally {
      if (!readyForHome.isCompleted) readyForHome.complete();
    }

    try {
      await AzanSchedulerService.scheduleUpcomingAzans();

      _setLoadingText('تجديد التذكيرات...');
      await SettingsNotificationBootstrap.restoreScheduledReminders();

      _setLoadingText('تجهيز التنبيهات...');
      await FajrAlarmService.scheduleAlarms();

      _setLoadingText('تحديث عناصر الواجهة...');
      unawaited(WidgetUpdateService.updateWidgets());
    } catch (error, stackTrace) {
      debugPrint('[scheduling] startup scheduling failed: $error\n$stackTrace');
    }
  }

  void _setLoadingText(String value) {
    if (!mounted || _navigated || _loadingText == value) return;
    setState(() => _loadingText = value);
  }

  Future<void> _goToHomeSmoothly() async {
    if (_navigated || !mounted) return;
    _navigated = true;

    await Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, __, ___) {
          return const LocationGate(child: MainNavigationScreen());
        },
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: const Color(0xFF03120F),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFF03120F),
          body: Stack(
            children: [
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0.0, -0.25),
                      radius: 1.15,
                      colors: [
                        Color(0xFF0E4D3F),
                        Color(0xFF06251F),
                        Color(0xFF03120F),
                      ],
                      stops: [0.0, 0.52, 1.0],
                    ),
                  ),
                ),
              ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _MinimalIslamicHaloPainter()),
                  ),
                ),
              ),
              Center(
                child: FadeTransition(
                  opacity: _fade,
                  child: SlideTransition(
                    position: _contentSlide,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ScaleTransition(
                          scale: _logoScale,
                          child: const _ChicLogoMedallion(),
                        ),
                        const SizedBox(height: 26),
                        const Text(
                          'مُؤمِن',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontSize: 40,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            height: 1.05,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 22,
                              height: 1,
                              color: const Color(
                                0xFFD4AF37,
                              ).withValues(alpha: 0.45),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8),
                              child: Icon(
                                Icons.auto_awesome,
                                size: 11,
                                color: Color(0xFFE7C96F),
                              ),
                            ),
                            Container(
                              width: 22,
                              height: 1,
                              color: const Color(
                                0xFFD4AF37,
                              ).withValues(alpha: 0.45),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'صديقك الصدوق للتقرب إلى الله',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'NotoSansArabic',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.78),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 36),
                        const _SleekProgressLine(),
                        const SizedBox(height: 14),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: Text(
                            _loadingText,
                            key: ValueKey(_loadingText),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'NotoSansArabic',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.58),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: bottomPadding + 22,
                left: 0,
                right: 0,
                child: FadeTransition(
                  opacity: _fade,
                  child: Text(
                    'اللهم اجعله علمًا نافعًا',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'NotoSansArabic',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFFFE9A7).withValues(alpha: 0.46),
                    ),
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

class _ChicLogoMedallion extends StatelessWidget {
  const _ChicLogoMedallion();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 128,
      height: 128,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF1BA),
            Color(0xFFD4AF37),
            Color(0xFF7D5D18),
            Color(0xFFEBD07A),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD4AF37).withValues(alpha: 0.22),
            blurRadius: 28,
            spreadRadius: -6,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            center: Alignment(-0.25, -0.3),
            radius: 0.95,
            colors: [Color(0xFF13604F), Color(0xFF0A3930), Color(0xFF05211B)],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.12),
            width: 0.8,
          ),
        ),
        child: Image.asset(
          'assets/images/moamen.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}

class _SleekProgressLine extends StatefulWidget {
  const _SleekProgressLine();

  @override
  State<_SleekProgressLine> createState() => _SleekProgressLineState();
}

class _SleekProgressLineState extends State<_SleekProgressLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: Container(
          width: 132,
          height: 3,
          color: Colors.white.withValues(alpha: 0.10),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final slide = (_controller.value * 2.2) - 0.6;
              return FractionalTranslation(
                translation: Offset(slide, 0),
                child: child,
              );
            },
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 58,
                height: 3,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0x00FFE9A8),
                      Color(0xFFFFE9A8),
                      Color(0xFF42C6A3),
                      Color(0x0042C6A3),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MinimalIslamicHaloPainter extends CustomPainter {
  const _MinimalIslamicHaloPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.42);

    final ringPaint = Paint()
      ..color = const Color(0xFFFFE9A8).withValues(alpha: 0.065)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Subtle concentric geometric rings around the centerpiece
    canvas.drawCircle(center, 112, ringPaint);
    canvas.drawCircle(
      center,
      152,
      ringPaint..color = const Color(0xFFFFE9A8).withValues(alpha: 0.035),
    );

    // Minimal Rub-el-Hizb (two overlapping squares rotated 45 deg)
    final rubPaint = Paint()
      ..color = const Color(0xFFFFE9A8).withValues(alpha: 0.055)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const side = 166.0;
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: side,
      height: side,
    );
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(14));

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.drawRRect(rrect, rubPaint);
    canvas.rotate(math.pi / 4);
    canvas.drawRRect(rrect, rubPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
