import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/prayer_times_service.dart';

const double _kaabaLatitude = 21.422487;
const double _kaabaLongitude = 39.826206;
const double _earthRadiusKm = 6371.0088;

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<CompassEvent>? _compassSubscription;

  _QiblaLocation? _location;
  double? _qiblaBearing;
  double? _distanceToKaabaKm;
  double? _deviceHeading;
  double? _headingAccuracy;

  bool _isLocating = true;
  bool _locationServiceOff = false;
  bool _permissionDeniedForever = false;
  bool _compassUnavailable = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _startCompass();
    _loadLocation();
  }

  @override
  void dispose() {
    _compassSubscription?.cancel();
    super.dispose();
  }

  bool get _supportsLiveCompass {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  bool get _hasLiveHeading => _supportsLiveCompass && _deviceHeading != null;

  double? get _relativeQiblaAngle {
    final bearing = _qiblaBearing;
    if (bearing == null) return null;
    return _normalizeDegrees(bearing - (_deviceHeading ?? 0));
  }

  bool get _isAligned {
    final relativeAngle = _relativeQiblaAngle;
    if (!_hasLiveHeading || relativeAngle == null) return false;
    final delta = math.min(relativeAngle, 360 - relativeAngle);
    return delta <= 5;
  }

  Future<void> _loadLocation() async {
    final stored = await PrayerTimesService.loadStoredLocation();
    if (stored != null && mounted) {
      _applyLocation(
        _QiblaLocation(
          latitude: stored.latitude,
          longitude: stored.longitude,
          label: stored.displayAddress,
          accuracyMeters: null,
          isFreshGps: false,
        ),
      );
    }

    await _refreshLocation(showLoading: stored == null);
  }

  Future<void> _refreshLocation({bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _isLocating = true;
        _statusMessage = null;
        _locationServiceOff = false;
        _permissionDeniedForever = false;
      });
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _setLocationIssue(
          message:
              'خدمة الموقع غير مفعلة. افتح إعدادات الموقع ثم أعد المحاولة.',
          serviceOff: true,
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        _setLocationIssue(
          message: 'تم رفض صلاحية الموقع. نحتاج موقعك لحساب القبلة بدقة.',
        );
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        _setLocationIssue(
          message:
              'صلاحية الموقع مرفوضة بشكل دائم. فعّلها من إعدادات التطبيق لحساب القبلة.',
          deniedForever: true,
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 15),
        ),
      );

      _applyLocation(
        _QiblaLocation(
          latitude: position.latitude,
          longitude: position.longitude,
          label: _formatCoordinates(position.latitude, position.longitude),
          accuracyMeters: position.accuracy,
          isFreshGps: true,
        ),
      );
    } on TimeoutException {
      _setLocationIssue(
        message:
            'استغرق تحديد الموقع وقتا أطول من المتوقع. يتم عرض آخر موقع محفوظ إن وجد.',
      );
    } catch (_) {
      _setLocationIssue(
        message: 'تعذر تحديد الموقع الآن. تأكد من تشغيل GPS ثم أعد المحاولة.',
      );
    }
  }

  void _applyLocation(_QiblaLocation location) {
    final bearing = _calculateQiblaBearing(
      location.latitude,
      location.longitude,
    );
    final distance = _calculateDistanceToKaaba(
      location.latitude,
      location.longitude,
    );

    if (!mounted) return;
    setState(() {
      _location = location;
      _qiblaBearing = bearing;
      _distanceToKaabaKm = distance;
      _isLocating = false;
      _locationServiceOff = false;
      _permissionDeniedForever = false;
      _statusMessage = location.isFreshGps
          ? 'تم تحديث الموقع وحساب اتجاه القبلة بدقة.'
          : 'يتم عرض آخر موقع محفوظ لحين تحديث GPS.';
    });
  }

  void _setLocationIssue({
    required String message,
    bool serviceOff = false,
    bool deniedForever = false,
  }) {
    if (!mounted) return;
    setState(() {
      _isLocating = false;
      _statusMessage = message;
      _locationServiceOff = serviceOff;
      _permissionDeniedForever = deniedForever;
    });
  }

  void _startCompass() {
    if (!_supportsLiveCompass) {
      _compassUnavailable = true;
      return;
    }

    final stream = FlutterCompass.events;
    if (stream == null) {
      _compassUnavailable = true;
      return;
    }

    _compassSubscription = stream.listen(
      (event) {
        final heading = event.heading;
        if (!mounted) return;

        if (heading == null) {
          setState(() => _compassUnavailable = true);
          return;
        }

        setState(() {
          _deviceHeading = _normalizeDegrees(heading);
          _headingAccuracy = event.accuracy;
          _compassUnavailable = false;
        });
      },
      onError: (_) {
        if (mounted) {
          setState(() => _compassUnavailable = true);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _QiblaColors.background(context),
        body: SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _buildTopBar()),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildCompassPanel(),
                    const SizedBox(height: 16),
                    _buildMetricsGrid(),
                    const SizedBox(height: 14),
                    _buildAccuracyPanel(),
                    const SizedBox(height: 14),
                    _buildActionPanel(),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            color: _QiblaColors.ink(context),
            tooltip: 'رجوع',
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'اتجاه القبلة',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _QiblaColors.ink(context),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 24,
                    fontWeight: FontWeight.w300,
                    height: 1.1,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'حساب جغرافي من موقعك إلى الكعبة',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _QiblaColors.muted(context),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 12,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            onPressed: _isLocating ? null : () => _refreshLocation(),
            icon: const Icon(Icons.my_location_rounded),
            color: _QiblaColors.emerald(context),
            tooltip: 'تحديث الموقع',
          ),
        ],
      ),
    );
  }

  Widget _buildCompassPanel() {
    final qiblaAngle = _relativeQiblaAngle;
    final bearing = _qiblaBearing;
    final heading = _deviceHeading;
    final hasBearing = qiblaAngle != null && bearing != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        color: _QiblaColors.surface(context),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _QiblaColors.line(context)),
        boxShadow: [
          BoxShadow(
            color: _QiblaColors.shadow(context),
            blurRadius: 30,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        children: [
          _StatusStrip(
            isAligned: _isAligned,
            hasLiveHeading: _hasLiveHeading,
            isLocating: _isLocating,
            compassUnavailable: _compassUnavailable,
          ),
          const SizedBox(height: 16),
          AspectRatio(
            aspectRatio: 1,
            child: CustomPaint(
              painter: _QiblaCompassPainter(
                isDark: AppScreenColors.isDark(context),
                qiblaAngle: hasBearing ? qiblaAngle : 0,
                heading: heading ?? 0,
                hasLiveHeading: _hasLiveHeading,
                hasBearing: hasBearing,
                isAligned: _isAligned,
              ),
              child: Center(
                child: _CompassCenter(
                  bearing: bearing,
                  hasLiveHeading: _hasLiveHeading,
                  isAligned: _isAligned,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            hasBearing
                ? '${_formatDegree(bearing)} من الشمال الحقيقي - ${_directionLabel(bearing)}'
                : 'جار حساب اتجاه القبلة',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _QiblaColors.ink(context),
              fontFamily: 'NotoSansArabic',
              fontSize: 15,
              fontWeight: FontWeight.w300,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _hasLiveHeading
                ? 'لف الهاتف حتى يصبح مؤشر القبلة أعلى الدائرة.'
                : 'على هذا الجهاز تظهر الزاوية من الشمال الحقيقي فقط.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _QiblaColors.muted(context),
              fontFamily: 'NotoSansArabic',
              fontSize: 12,
              fontWeight: FontWeight.w300,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid() {
    final location = _location;

    return LayoutBuilder(
      builder: (context, constraints) {
        final useTwoColumns = constraints.maxWidth >= 360;
        final tiles = [
          _MetricTile(
            icon: Icons.explore_rounded,
            title: 'زاوية القبلة',
            value: _qiblaBearing == null ? '--' : _formatDegree(_qiblaBearing!),
            subtitle: 'من الشمال الحقيقي',
          ),
          _MetricTile(
            icon: Icons.straighten_rounded,
            title: 'المسافة',
            value: _distanceToKaabaKm == null
                ? '--'
                : _formatDistance(_distanceToKaabaKm!),
            subtitle: 'إلى الكعبة المشرفة',
          ),
          _MetricTile(
            icon: Icons.navigation_rounded,
            title: 'اتجاه الهاتف',
            value: _hasLiveHeading ? _formatDegree(_deviceHeading!) : '--',
            subtitle: _hasLiveHeading ? 'حساس البوصلة يعمل' : 'غير متاح الآن',
          ),
          _MetricTile(
            icon: Icons.location_on_rounded,
            title: 'الموقع',
            value: location == null ? '--' : _shortLocation(location.label),
            subtitle: location == null
                ? 'لم يتم تحديده'
                : location.isFreshGps
                ? 'GPS مباشر'
                : 'آخر موقع محفوظ',
          ),
        ];

        if (!useTwoColumns) {
          return Column(
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                tiles[i],
                if (i != tiles.length - 1) const SizedBox(height: 10),
              ],
            ],
          );
        }

        return GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.45,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: tiles,
        );
      },
    );
  }

  Widget _buildAccuracyPanel() {
    final location = _location;
    final locationAccuracy = location?.accuracyMeters;
    final headingAccuracy = _headingAccuracy;
    final compassText = _compassAccuracyText(headingAccuracy);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _QiblaColors.surface(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _QiblaColors.line(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'مراجعة الدقة',
            style: TextStyle(
              color: _QiblaColors.ink(context),
              fontFamily: 'NotoSansArabic',
              fontSize: 15,
              fontWeight: FontWeight.w300,
            ),
          ),
          const SizedBox(height: 12),
          _AccuracyRow(
            icon: Icons.gps_fixed_rounded,
            label: 'دقة GPS',
            value: locationAccuracy == null
                ? 'غير متاحة'
                : '${_toArabicDigits(locationAccuracy.round())} م',
            isGood: locationAccuracy != null && locationAccuracy <= 50,
          ),
          const SizedBox(height: 10),
          _AccuracyRow(
            icon: Icons.compass_calibration_rounded,
            label: 'معايرة البوصلة',
            value: compassText,
            isGood:
                _hasLiveHeading &&
                (headingAccuracy == null || headingAccuracy <= 20),
          ),
        ],
      ),
    );
  }

  Widget _buildActionPanel() {
    final message =
        _statusMessage ??
        (_isLocating
            ? 'جار تحديد موقعك وحساب اتجاه القبلة.'
            : 'ضع الهاتف بعيدا عن المعادن والمغناطيس للحصول على أفضل قراءة.');

    IconData actionIcon = Icons.refresh_rounded;
    String actionLabel = 'تحديث الحساب';
    VoidCallback action = () => _refreshLocation();

    if (_locationServiceOff) {
      actionIcon = Icons.settings_rounded;
      actionLabel = 'فتح إعدادات الموقع';
      action = () => Geolocator.openLocationSettings();
    } else if (_permissionDeniedForever) {
      actionIcon = Icons.app_settings_alt_rounded;
      actionLabel = 'فتح إعدادات التطبيق';
      action = () => Geolocator.openAppSettings();
    }

    final isDark = AppScreenColors.isDark(context);
    final statusColor = _isAligned
        ? _QiblaColors.gold(context)
        : (_locationServiceOff || _permissionDeniedForever
            ? _QiblaColors.warning(context)
            : _QiblaColors.emerald(context));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _QiblaColors.surface(context),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _QiblaColors.line(context)),
        boxShadow: [
          BoxShadow(
            color: _QiblaColors.shadow(context),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: isDark ? 0.18 : 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(
                  _isAligned
                      ? Icons.check_circle_rounded
                      : (_locationServiceOff || _permissionDeniedForever
                          ? Icons.warning_amber_rounded
                          : Icons.info_outline_rounded),
                  color: statusColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: _QiblaColors.ink(context),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w300,
                    height: 1.55,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: _isLocating ? null : action,
              icon: _isLocating
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(actionIcon, size: 18),
              label: Text(actionLabel),
              style: FilledButton.styleFrom(
                backgroundColor: statusColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: statusColor.withValues(
                  alpha: 0.55,
                ),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontFamily: 'NotoSansArabic',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w300,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QiblaCompassPainter extends CustomPainter {
  const _QiblaCompassPainter({
    required this.isDark,
    required this.qiblaAngle,
    required this.heading,
    required this.hasLiveHeading,
    required this.hasBearing,
    required this.isAligned,
  });

  final bool isDark;
  final double qiblaAngle;
  final double heading;
  final bool hasLiveHeading;
  final bool hasBearing;
  final bool isAligned;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final outerRadius = radius - 6;
    final ringRadius = radius - 30;

    final outerPaint = Paint()
      ..color = _QiblaColors.inkFor(isDark)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final ringPaint = Paint()
      ..color = _QiblaColors.lineFor(isDark)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final tickPaint = Paint()
      ..color = _QiblaColors.inkFor(isDark).withValues(alpha: 0.70)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6;

    canvas.drawCircle(center, outerRadius, outerPaint);
    canvas.drawCircle(center, ringRadius, ringPaint);
    canvas.drawCircle(center, ringRadius * 0.72, ringPaint);

    for (var degree = 0; degree < 360; degree += 10) {
      final isMajor = degree % 30 == 0;
      final angle = degree.toDouble() - (hasLiveHeading ? heading : 0.0);
      final start = _polarPoint(center, angle, ringRadius - (isMajor ? 14 : 8));
      final end = _polarPoint(center, angle, ringRadius);
      tickPaint
        ..strokeWidth = isMajor ? 2.2 : 1.2
        ..color = isMajor
            ? _QiblaColors.inkFor(isDark).withValues(alpha: 0.72)
            : _QiblaColors.mutedFor(isDark).withValues(alpha: 0.42);
      canvas.drawLine(start, end, tickPaint);
    }

    _drawCardinal(canvas, center, ringRadius - 36, 'ش', 0);
    _drawCardinal(canvas, center, ringRadius - 36, 'ق', 90);
    _drawCardinal(canvas, center, ringRadius - 36, 'ج', 180);
    _drawCardinal(canvas, center, ringRadius - 36, 'غ', 270);

    final topMarker = Path()
      ..moveTo(center.dx, 18)
      ..lineTo(center.dx - 8, 32)
      ..lineTo(center.dx + 8, 32)
      ..close();
    canvas.drawPath(
      topMarker,
      Paint()..color = isAligned ? _QiblaColors.goldFor(isDark) : _QiblaColors.emeraldFor(isDark),
    );

    if (hasBearing) {
      _drawQiblaPointer(canvas, center, ringRadius * 0.98);
    }
  }

  void _drawCardinal(
    Canvas canvas,
    Offset center,
    double radius,
    String text,
    double bearing,
  ) {
    final angle = bearing - (hasLiveHeading ? heading : 0);
    final position = _polarPoint(center, angle, radius);
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: bearing == 0 ? _QiblaColors.emeraldFor(isDark) : _QiblaColors.inkFor(isDark),
          fontFamily: 'NotoSansArabic',
          fontSize: 17,
          fontWeight: FontWeight.w300,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();

    painter.paint(
      canvas,
      Offset(position.dx - painter.width / 2, position.dy - painter.height / 2),
    );
  }

  void _drawQiblaPointer(Canvas canvas, Offset center, double radius) {
    final tip = _polarPoint(center, qiblaAngle, radius * 0.78);
    final tail = _polarPoint(center, qiblaAngle + 180, radius * 0.34);
    final left = _polarPoint(center, qiblaAngle - 90, 16);
    final right = _polarPoint(center, qiblaAngle + 90, 16);

    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(center.dx + left.dx - center.dx, center.dy + left.dy - center.dy)
      ..lineTo(tail.dx, tail.dy)
      ..lineTo(
        center.dx + right.dx - center.dx,
        center.dy + right.dy - center.dy,
      )
      ..close();

    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.26), 7, true);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: [_QiblaColors.goldFor(isDark), _QiblaColors.emeraldFor(isDark)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    canvas.drawCircle(center, 8, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _QiblaCompassPainter oldDelegate) {
    return oldDelegate.qiblaAngle != qiblaAngle ||
        oldDelegate.heading != heading ||
        oldDelegate.hasLiveHeading != hasLiveHeading ||
        oldDelegate.hasBearing != hasBearing ||
        oldDelegate.isAligned != isAligned;
  }
}

class _CompassCenter extends StatelessWidget {
  const _CompassCenter({
    required this.bearing,
    required this.hasLiveHeading,
    required this.isAligned,
  });

  final double? bearing;
  final bool hasLiveHeading;
  final bool isAligned;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 116,
      height: 116,
      decoration: BoxDecoration(
        color: _QiblaColors.centerBg(context),
        shape: BoxShape.circle,
        border: Border.all(
          color: AppScreenColors.isDark(context)
              ? _QiblaColors.gold(context).withValues(alpha: 0.55)
              : Colors.white,
          width: 5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isAligned ? Icons.done_rounded : Icons.square_rounded,
            color: _QiblaColors.gold(context),
            size: 30,
          ),
          const SizedBox(height: 6),
          Text(
            bearing == null ? '--' : _formatDegree(bearing!),
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'NotoSansArabic',
              fontSize: 18,
              fontWeight: FontWeight.w300,
              height: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            hasLiveHeading ? 'مباشر' : 'حساب',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.64),
              fontFamily: 'NotoSansArabic',
              fontSize: 10,
              fontWeight: FontWeight.w300,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusStrip extends StatelessWidget {
  const _StatusStrip({
    required this.isAligned,
    required this.hasLiveHeading,
    required this.isLocating,
    required this.compassUnavailable,
  });

  final bool isAligned;
  final bool hasLiveHeading;
  final bool isLocating;
  final bool compassUnavailable;

  @override
  Widget build(BuildContext context) {
    String text;
    Color color;
    IconData icon;

    if (isLocating) {
      text = 'جار تحديد الموقع';
      color = _QiblaColors.warning(context);
      icon = Icons.gps_fixed_rounded;
    } else if (isAligned) {
      text = 'أنت على اتجاه القبلة';
      color = _QiblaColors.emerald(context);
      icon = Icons.check_circle_rounded;
    } else if (hasLiveHeading) {
      text = 'البوصلة تعمل الآن';
      color = _QiblaColors.emerald(context);
      icon = Icons.explore_rounded;
    } else if (compassUnavailable) {
      text = 'حساس البوصلة غير متاح';
      color = _QiblaColors.warning(context);
      icon = Icons.sensors_off_rounded;
    } else {
      text = 'حساب اتجاه القبلة';
      color = _QiblaColors.emerald(context);
      icon = Icons.calculate_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 7),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontFamily: 'NotoSansArabic',
              fontSize: 12,
              fontWeight: FontWeight.w300,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _QiblaColors.surface(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _QiblaColors.line(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _QiblaColors.emerald(context).withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: _QiblaColors.emerald(context), size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _QiblaColors.muted(context),
                    fontFamily: 'NotoSansArabic',
                    fontSize: 11,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _QiblaColors.ink(context),
              fontFamily: 'NotoSansArabic',
              fontSize: 18,
              fontWeight: FontWeight.w300,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _QiblaColors.muted(context),
              fontFamily: 'NotoSansArabic',
              fontSize: 10,
              fontWeight: FontWeight.w300,
            ),
          ),
        ],
      ),
    );
  }
}

class _AccuracyRow extends StatelessWidget {
  const _AccuracyRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.isGood,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isGood;

  @override
  Widget build(BuildContext context) {
    final color = isGood ? _QiblaColors.emerald(context) : _QiblaColors.warning(context);

    return Row(
      children: [
        Icon(icon, color: color, size: 19),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: _QiblaColors.ink(context),
              fontFamily: 'NotoSansArabic',
              fontSize: 12,
              fontWeight: FontWeight.w300,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontFamily: 'NotoSansArabic',
              fontSize: 11,
              fontWeight: FontWeight.w300,
            ),
          ),
        ),
      ],
    );
  }
}

class _QiblaLocation {
  const _QiblaLocation({
    required this.latitude,
    required this.longitude,
    required this.label,
    required this.accuracyMeters,
    required this.isFreshGps,
  });

  final double latitude;
  final double longitude;
  final String label;
  final double? accuracyMeters;
  final bool isFreshGps;
}

class _QiblaColors {
  static Color background(BuildContext context) =>
      AppScreenColors.background(context);
  static Color surface(BuildContext context) => AppScreenColors.surface(context);
  static Color ink(BuildContext context) => AppScreenColors.text(context);
  static Color muted(BuildContext context) => AppScreenColors.muted(context);
  static Color line(BuildContext context) => AppScreenColors.border(context);
  static Color inkFor(bool dark) => AppThemeColors.text(dark);
  static Color mutedFor(bool dark) => AppThemeColors.muted(dark);
  static Color lineFor(bool dark) => AppThemeColors.border(dark);
  static Color shadow(BuildContext context) => AppScreenColors.shadow(context);
  static Color centerBg(BuildContext context) => AppScreenColors.isDark(context)
      ? const Color(0xFF0A3328)
      : const Color(0xFF102D25);

  // Context-aware color methods
  static Color emerald(BuildContext context) =>
      emeraldFor(AppScreenColors.isDark(context));
  static Color gold(BuildContext context) =>
      goldFor(AppScreenColors.isDark(context));
  static Color warning(BuildContext context) =>
      warningFor(AppScreenColors.isDark(context));

  // isDark-based methods for CustomPainter (no BuildContext)
  static Color emeraldFor(bool dark) =>
      dark ? const Color(0xFF10B981) : const Color(0xFF08785C);
  static Color goldFor(bool dark) =>
      dark ? const Color(0xFFF59E0B) : const Color(0xFFD7A642);
  static Color warningFor(bool dark) =>
      dark ? const Color(0xFFF59E0B) : const Color(0xFFC07613);
}

double _calculateQiblaBearing(double latitude, double longitude) {
  final lat1 = _toRadians(latitude);
  final lat2 = _toRadians(_kaabaLatitude);
  final deltaLongitude = _toRadians(_kaabaLongitude - longitude);

  final y = math.sin(deltaLongitude) * math.cos(lat2);
  final x =
      math.cos(lat1) * math.sin(lat2) -
      math.sin(lat1) * math.cos(lat2) * math.cos(deltaLongitude);

  return _normalizeDegrees(_toDegrees(math.atan2(y, x)));
}

double _calculateDistanceToKaaba(double latitude, double longitude) {
  final lat1 = _toRadians(latitude);
  final lat2 = _toRadians(_kaabaLatitude);
  final deltaLatitude = _toRadians(_kaabaLatitude - latitude);
  final deltaLongitude = _toRadians(_kaabaLongitude - longitude);

  final a =
      math.pow(math.sin(deltaLatitude / 2), 2) +
      math.cos(lat1) *
          math.cos(lat2) *
          math.pow(math.sin(deltaLongitude / 2), 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

  return _earthRadiusKm * c;
}

Offset _polarPoint(Offset center, double degrees, double radius) {
  final radians = _toRadians(degrees);
  return Offset(
    center.dx + math.sin(radians) * radius,
    center.dy - math.cos(radians) * radius,
  );
}

double _normalizeDegrees(double value) {
  final normalized = value % 360;
  return normalized < 0 ? normalized + 360 : normalized;
}

double _toRadians(double degrees) => degrees * math.pi / 180;

double _toDegrees(double radians) => radians * 180 / math.pi;

String _formatDegree(double value) {
  return '${_toArabicDigits(_normalizeDegrees(value).toStringAsFixed(1))}°';
}

String _formatDistance(double kilometers) {
  if (kilometers >= 1000) {
    return '${_toArabicDigits(kilometers.round())} كم';
  }
  return '${_toArabicDigits(kilometers.toStringAsFixed(1))} كم';
}

String _formatCoordinates(double latitude, double longitude) {
  return '${_toArabicDigits(latitude.toStringAsFixed(5))}, ${_toArabicDigits(longitude.toStringAsFixed(5))}';
}

String _shortLocation(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return '--';
  if (trimmed.length <= 18) return trimmed;
  return '${trimmed.substring(0, 18)}...';
}

String _directionLabel(double bearing) {
  final normalized = _normalizeDegrees(bearing);
  const labels = [
    'شمال',
    'شمال شرقي',
    'شرق',
    'جنوب شرقي',
    'جنوب',
    'جنوب غربي',
    'غرب',
    'شمال غربي',
  ];
  final index = ((normalized + 22.5) ~/ 45) % labels.length;
  return labels[index];
}

String _compassAccuracyText(double? accuracy) {
  if (accuracy == null) return 'غير متاحة';
  if (accuracy <= 10) return 'ممتازة';
  if (accuracy <= 20) return 'جيدة';
  return 'تحتاج معايرة';
}

String _toArabicDigits(Object value) {
  const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return value
      .toString()
      .replaceAllMapped(
        RegExp(r'\d'),
        (match) => digits[int.parse(match.group(0)!)],
      )
      .replaceAll('.', '٫');
}
