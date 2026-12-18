import 'dart:async';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:moamen_app/MainNavigationScreen.dart';
import 'package:moamen_app/location_allow.dart';
import 'package:moamen_app/azan_scheduler_service.dart';
import 'package:moamen_app/fajr_alarm_service.dart';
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
  late final Animation<double> _logoFloat;
  late final Animation<double> _contentSlide;
  late final Animation<double> _glowPulse;

  String _loadingText = 'جاري تهيئة التطبيق...';
  bool _navigated = false;

  static const Duration _minSplashDuration = Duration(milliseconds: 1700);

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.62, curve: Curves.easeOutCubic),
    );

    _logoScale = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.72, curve: Curves.easeOutBack),
      ),
    );

    _logoFloat = Tween<double>(begin: 14, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 0.88, curve: Curves.easeOutCubic),
      ),
    );

    _contentSlide = Tween<double>(begin: 18, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.20, 0.92, curve: Curves.easeOutCubic),
      ),
    );

    _glowPulse = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 1.0, curve: Curves.easeInOutCubic),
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
    precacheImage(const AssetImage('assets/images/moamen.png'), context);
  }

  Future<void> _initializeAppSmoothly() async {
    final splashTimer = Future<void>.delayed(_minSplashDuration);
    final readyForHome = Completer<void>();

    // الشغل بيمشي في مساره لوحده؛ إحنا بنستنى الجزء اللي الرئيسية محتاجاه
    // والحد الأدنى لمدة السبلاش، وبعد كده بنفتح الرئيسية على طول.
    unawaited(_runStartupWork(readyForHome));

    await Future.wait<void>([splashTimer, readyForHome.future]);
    if (!mounted) return;
    await _goToHomeSmoothly();
  }

  Future<void> _runStartupWork(Completer<void> readyForHome) async {
    // 1) اللي الرئيسية محتاجاه فعلاً قبل ما تظهر.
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

    // 2) الجدولة والتذكيرات: بتكمل بعد ما التطبيق يفتح، ومش بتوقف الفتح.
    // أي فشل هنا بيتسجل في اللوج بدل ما يتخبى.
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
    // بعد ما نبدأ الانتقال للرئيسية مفيش داعي نلمس الواجهة خالص،
    // والشغل اللي في الخلفية بيكمل عادي.
    if (!mounted || _navigated || _loadingText == value) return;
    setState(() => _loadingText = value);
  }

  Future<void> _goToHomeSmoothly() async {
    if (_navigated) return;
    _navigated = true;
    if (!mounted) return;

    await Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, __, ___) {
          return const LocationGate(child: MainNavigationScreen());
        },
        transitionsBuilder: (_, animation, __, child) => child,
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

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.22, -0.34),
                    radius: 1.25,
                    colors: [
                      Color(0xFF16836B),
                      Color(0xFF073B34),
                      Color(0xFF031914),
                    ],
                    stops: [0.0, 0.48, 1.0],
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(painter: _IslamicPatternPainter()),
              ),
            ),
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, -0.16),
                          radius: 0.72 + (_glowPulse.value * 0.08),
                          colors: [
                            const Color(0xFFFFE9A8).withValues(
                              alpha: 0.11 + (_glowPulse.value * 0.04),
                            ),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            Center(
              child: FadeTransition(
                opacity: _fade,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    return Transform.translate(
                      offset: Offset(0, _contentSlide.value),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.translate(
                            offset: Offset(0, _logoFloat.value),
                            child: ScaleTransition(
                              scale: _logoScale,
                              child: const _PremiumLogo(),
                            ),
                          ),
                          const SizedBox(height: 28),
                          const Text(
                            'مُؤمِن',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'NotoSansArabic',
                              fontSize: 40,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              height: 1,
                              letterSpacing: 0.2,
                            ),
                          ),
                          const SizedBox(height: 11),
                          Text(
                            'صديقك الصدوق للتقرب إلى الله',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'NotoSansArabic',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.78),
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 34),
                          const _SoftLoader(),
                          const SizedBox(height: 18),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 320),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, animation) {
                              return FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                  position: Tween<Offset>(
                                    begin: const Offset(0, 0.18),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                              );
                            },
                            child: Text(
                              _loadingText,
                              key: ValueKey(_loadingText),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'NotoSansArabic',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.66),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            Positioned(
              bottom: bottomPadding + 26,
              left: 0,
              right: 0,
              child: FadeTransition(
                opacity: _fade,
                child: Text(
                  'اللهم اجعله علمًا نافعًا',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'NotoSansArabic',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.52),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PremiumLogo extends StatelessWidget {
  const _PremiumLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 148,
      height: 148,
      padding: const EdgeInsets.all(4.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const SweepGradient(
          colors: [
            Color(0xFFFFF1B8),
            Color(0xFFD3A43D),
            Color(0xFF8D671B),
            Color(0xFFFFE9A8),
            Color(0xFFFFF1B8),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFCDA036).withValues(alpha: 0.34),
            blurRadius: 44,
            spreadRadius: -10,
            offset: const Offset(0, 18),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 28,
            spreadRadius: -12,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            center: Alignment(-0.26, -0.34),
            radius: 0.96,
            colors: [Color(0xFF156B59), Color(0xFF0B3D33), Color(0xFF062A24)],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: Image.asset(
          'assets/images/moamen.png',
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}

class _SoftLoader extends StatefulWidget {
  const _SoftLoader();

  @override
  State<_SoftLoader> createState() => _SoftLoaderState();
}

class _SoftLoaderState extends State<_SoftLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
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
      child: SizedBox(
        width: 52,
        height: 52,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _SoftLoaderPainter(progress: _controller.value),
            );
          },
        ),
      ),
    );
  }
}

class _SoftLoaderPainter extends CustomPainter {
  final double progress;
  const _SoftLoaderPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 4;

    final basePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final activePaint = Paint()
      ..shader = const SweepGradient(
        colors: [
          Color(0x00FFE9A8),
          Color(0xFFFFE9A8),
          Color(0xFFFFFFFF),
          Color(0x00FFE9A8),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, basePaint);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(progress * math.pi * 2);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 1.28,
      false,
      activePaint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SoftLoaderPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _IslamicPatternPainter extends CustomPainter {
  const _IslamicPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.032)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (double x = -size.height; x < size.width + size.height; x += 58) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        linePaint,
      );
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        linePaint,
      );
    }

    final goldPaint = Paint()
      ..color = const Color(0xFFFFE9A8).withValues(alpha: 0.105)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15;

    final topLeft = Offset(size.width * 0.16, size.height * 0.17);
    final bottomRight = Offset(size.width * 0.86, size.height * 0.78);

    for (int i = 0; i < 4; i++) {
      canvas.drawCircle(topLeft, 42 + i * 21, goldPaint);
      canvas.drawCircle(bottomRight, 38 + i * 23, goldPaint);
    }

    final glowPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [Colors.white.withValues(alpha: 0.11), Colors.transparent],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * 0.50, size.height * 0.42),
              radius: 230,
            ),
          );

    canvas.drawCircle(
      Offset(size.width * 0.50, size.height * 0.42),
      230,
      glowPaint,
    );

    final starPaint = Paint()
      ..color = const Color(0xFFFFE9A8).withValues(alpha: 0.075)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (double y = 104; y < size.height; y += 188) {
      for (double x = 58; x < size.width; x += 166) {
        _drawEightPointStar(canvas, Offset(x, y), 17, starPaint);
      }
    }
  }

  void _drawEightPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    final path = Path();

    for (int i = 0; i < 16; i++) {
      final angle = -math.pi / 2 + (math.pi * 2 * i / 16);
      final r = i.isEven ? radius : radius * 0.45;
      final point = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );

      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }

    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
