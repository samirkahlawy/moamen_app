import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:moamen_app/azan_scheduler_service.dart';
import 'package:moamen_app/prayer_silent_service.dart';
import 'package:moamen_app/prayer_countdown_notification_service.dart';
import 'package:moamen_app/prayer_times_service.dart';
import 'package:moamen_app/widget_update_service.dart';

const String userLocationFlowDoneKey = 'user_location_flow_done';
const String userLocationSkippedKey = 'user_location_skipped';
const String userLocationAddressKey = 'user_location_address';
const String userLocationLatitudeKey = 'user_location_latitude';
const String userLocationLongitudeKey = 'user_location_longitude';

class UserLocationData {
  const UserLocationData({
    required this.latitude,
    required this.longitude,
    required this.address,
  });

  final double latitude;
  final double longitude;
  final String address;
}

class LocationGate extends StatefulWidget {
  const LocationGate({super.key, required this.child});

  final Widget child;

  @override
  State<LocationGate> createState() => _LocationGateState();
}

class _LocationGateState extends State<LocationGate> {
  bool? _isFlowDone;

  @override
  void initState() {
    super.initState();
    _loadLocationDecision();
  }

  Future<void> _loadLocationDecision() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    setState(() {
      _isFlowDone = prefs.getBool(userLocationFlowDoneKey) ?? false;
    });
  }

  void _finishFlow() {
    setState(() {
      _isFlowDone = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isFlowDone = _isFlowDone;

    if (isFlowDone == null) {
      return const Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: _LocationAllowColors.background,
          body: Center(
            child: CircularProgressIndicator(
              color: _LocationAllowColors.primaryGreen,
            ),
          ),
        ),
      );
    }

    if (isFlowDone) {
      return widget.child;
    }

    return LocationAllowScreen(onFinished: _finishFlow);
  }
}

class LocationAllowScreen extends StatefulWidget {
  const LocationAllowScreen({super.key, this.onFinished, this.onLocationSaved});

  final VoidCallback? onFinished;
  final ValueChanged<UserLocationData>? onLocationSaved;

  @override
  State<LocationAllowScreen> createState() => _LocationAllowScreenState();
}

class _LocationAllowScreenState extends State<LocationAllowScreen> {
  bool _isLoading = false;

  Future<void> _allowLocation() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await _showLocationServiceDialog();
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        _showSnackBar('لم يتم السماح بالوصول للموقع');
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        await _showAppSettingsDialog();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 18),
        ),
      );
      final address = await _resolveAddress(position);
      final locationData = UserLocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        address: address,
      );

      await _saveLocation(locationData);
      widget.onLocationSaved?.call(locationData);

      if (!mounted) return;
      _showSnackBar('تم تحديد موقعك بنجاح');
      _finish();
    } on TimeoutException {
      _showSnackBar('استغرق تحديد الموقع وقتا أطول من المتوقع');
    } catch (_) {
      _showSnackBar('تعذر تحديد موقعك الآن، حاول مرة أخرى');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _skipLocation() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(userLocationFlowDoneKey, true);
    await prefs.setBool(userLocationSkippedKey, true);
    _finish();
  }

  Future<void> _saveLocation(UserLocationData locationData) async {
    PrayerTimesService.clearCache();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(userLocationFlowDoneKey, true);
    await prefs.setBool(userLocationSkippedKey, false);
    await prefs.setString(userLocationAddressKey, locationData.address);
    await prefs.setDouble(userLocationLatitudeKey, locationData.latitude);
    await prefs.setDouble(userLocationLongitudeKey, locationData.longitude);
    // جدولة مواقيت الصلاة للأذان بناءً على الموقع الجديد
    unawaited(AzanSchedulerService.scheduleUpcomingAzans());
    unawaited(PrayerSilentService.rescheduleIfEnabled());
    unawaited(PrayerCountdownNotificationService.rescheduleIfEnabled());
    unawaited(WidgetUpdateService.updateWidgets());
  }

  Future<String> _resolveAddress(Position position) async {
    try {
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isEmpty) {
        return _formatCoordinates(position);
      }

      final place = placemarks.first;
      final addressParts = [
        place.street,
        place.subLocality,
        place.locality,
        place.administrativeArea,
        place.country,
      ];
      final cleanedParts = <String>[];

      for (final part in addressParts) {
        final value = part?.trim();
        if (value != null &&
            value.isNotEmpty &&
            !cleanedParts.contains(value)) {
          cleanedParts.add(value);
        }
      }

      if (cleanedParts.isEmpty) {
        return _formatCoordinates(position);
      }

      return cleanedParts.join('، ');
    } catch (_) {
      return _formatCoordinates(position);
    }
  }

  String _formatCoordinates(Position position) {
    return '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
  }

  Future<void> _showLocationServiceDialog() {
    return showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('تشغيل خدمة الموقع'),
          content: const Text('يرجى تشغيل خدمة الموقع من إعدادات الجهاز.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await Geolocator.openLocationSettings();
              },
              child: const Text('فتح الإعدادات'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showAppSettingsDialog() {
    return showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('صلاحية الموقع غير مفعلة'),
          content: const Text(
            'تم منع صلاحية الموقع بشكل دائم. يمكنك تفعيلها من إعدادات التطبيق.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await Geolocator.openAppSettings();
              },
              child: const Text('فتح الإعدادات'),
            ),
          ],
        );
      },
    );
  }

  void _showSnackBar(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.right,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _finish() {
    if (widget.onFinished != null) {
      widget.onFinished!();
      return;
    }

    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final isCompact = screenHeight < 720;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _LocationAllowColors.background,
        body: Stack(
          children: [
            const Positioned.fill(child: _LocationBackground()),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          24,
                          isCompact ? 18 : 38,
                          24,
                          18,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              children: [
                                _PinBadge(isCompact: isCompact),
                                SizedBox(height: isCompact ? 18 : 26),
                                const Text(
                                  'تحديد الموقع',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _LocationAllowColors.title,
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'نحتاج إلى موقعك لحساب أوقات الصلاة الدقيقة في منطقتك وإظهار المساجد القريبة منك',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _LocationAllowColors.mutedText,
                                    fontSize: 13,
                                    height: 1.65,
                                  ),
                                ),
                                SizedBox(height: isCompact ? 22 : 32),
                                const _FeatureTile(
                                  icon: Icons.access_time_rounded,
                                  title: 'أوقات الصلاة الدقيقة',
                                  subtitle: 'حساب دقيق بناء على موقعك',
                                ),
                                const SizedBox(height: 14),
                                const _FeatureTile(
                                  icon: Icons.navigation_rounded,
                                  title: 'المساجد القريبة',
                                  subtitle: 'اكتشف المساجد من حولك',
                                ),
                                const SizedBox(height: 14),
                                const _FeatureTile(
                                  icon: Icons.shield_outlined,
                                  title: 'خصوصية محمية',
                                  subtitle: 'بياناتك آمنة ومحمية',
                                ),
                              ],
                            ),
                            Padding(
                              padding: EdgeInsets.only(
                                top: isCompact ? 24 : 34,
                              ),
                              child: Column(
                                children: [
                                  SizedBox(
                                    width: double.infinity,
                                    height: 56,
                                    child: ElevatedButton.icon(
                                      onPressed: _isLoading
                                          ? null
                                          : _allowLocation,
                                      icon: _isLoading
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.location_on_outlined,
                                              size: 18,
                                            ),
                                      label: Text(
                                        _isLoading
                                            ? 'جاري تحديد الموقع...'
                                            : 'السماح بالوصول للموقع',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        elevation: 10,
                                        shadowColor: _LocationAllowColors
                                            .primaryGreen
                                            .withValues(alpha: 0.28),
                                        backgroundColor:
                                            _LocationAllowColors.primaryGreen,
                                        foregroundColor: Colors.white,
                                        disabledBackgroundColor:
                                            _LocationAllowColors.primaryGreen
                                                .withValues(alpha: 0.72),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  TextButton(
                                    onPressed: _isLoading
                                        ? null
                                        : _skipLocation,
                                    child: const Text(
                                      'تخطي الآن',
                                      style: TextStyle(
                                        color: _LocationAllowColors.lightText,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.shield_outlined,
                                        size: 14,
                                        color: _LocationAllowColors.lightText,
                                      ),
                                      SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          'يمكنك تغيير هذا الإعداد لاحقا من الإعدادات',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color:
                                                _LocationAllowColors.lightText,
                                            fontSize: 11,
                                          ),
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
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationAllowColors {
  static const background = Color(0xFFFBFAF7);
  static const primaryGreen = Color(0xFF0F8567);
  static const softGreen = Color(0xFFE8F2EE);
  static const title = Color(0xFF2A2D2B);
  static const body = Color(0xFF4A4F4C);
  static const mutedText = Color(0xFF8A928E);
  static const lightText = Color(0xFF9FA7A3);
  static const cardShadow = Color(0x14000000);
  static const goldStroke = Color(0xFFF1EAD7);
}

class _PinBadge extends StatelessWidget {
  const _PinBadge({required this.isCompact});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final outerSize = isCompact ? 108.0 : 122.0;
    final innerSize = isCompact ? 78.0 : 90.0;

    return Container(
      width: outerSize,
      height: outerSize,
      decoration: BoxDecoration(
        color: _LocationAllowColors.goldStroke,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: innerSize,
          height: innerSize,
          decoration: BoxDecoration(
            color: _LocationAllowColors.primaryGreen,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Icon(
            Icons.location_on_outlined,
            color: Colors.white,
            size: 42,
          ),
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: _LocationAllowColors.cardShadow,
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: _LocationAllowColors.softGreen,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: _LocationAllowColors.primaryGreen,
              size: 21,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _LocationAllowColors.body,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _LocationAllowColors.mutedText,
                    fontSize: 11,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationBackground extends StatelessWidget {
  const _LocationBackground();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _LocationBackgroundPainter());
  }
}

class _LocationBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final greenPaint = Paint()
      ..color = _LocationAllowColors.softGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final goldPaint = Paint()
      ..color = _LocationAllowColors.goldStroke.withValues(alpha: 0.82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawCircle(
      Offset(size.width * 0.95, -8),
      size.width * 0.24,
      greenPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.55, size.height * 0.55),
      size.width * 0.34,
      greenPaint,
    );
    canvas.drawCircle(
      Offset(-12, size.height * 0.98),
      size.width * 0.22,
      goldPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width * 0.10, size.height * 0.43),
        radius: size.width * 0.32,
      ),
      -0.8,
      1.5,
      false,
      greenPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
