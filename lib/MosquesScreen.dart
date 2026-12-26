import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:adhan/adhan.dart' as adhan;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:moamen_app/app_theme.dart';
import 'package:moamen_app/prayer_times_service.dart';
import 'package:url_launcher/url_launcher.dart';

// ─────────────────────────────────────────────
//  Design tokens
// ─────────────────────────────────────────────
class _DS {
  _DS._();

  // Palette
  static const emerald = Color(0xFF059669);
  static const emeraldDark = Color(0xFF047857);
  static const emeraldDeep = Color(0xFF064E3B);
  static const emeraldSoft = Color(0xFFD1FAE5);
  static const emeraldMid = Color(0xFF6EE7B7);
  static const amber = Color(0xFFF59E0B);
  static const amberSoft = Color(0xFFFEF3C7);
  static const rose = Color(0xFFEF4444);
  static const sky = Color(0xFF0EA5E9);

  static Color sand(BuildContext context) => AppScreenColors.isDark(context)
      ? AppThemeColors.darkBackground
      : const Color(0xFFFAF7F2);

  static Color ink(BuildContext context) => AppScreenColors.text(context);

  static Color inkLight(BuildContext context) => AppScreenColors.isDark(context)
      ? AppScreenColors.muted(context)
      : const Color(0xFF374151);

  static Color muted(BuildContext context) => AppScreenColors.muted(context);

  static Color divider(BuildContext context) => AppScreenColors.border(context);

  static Color cardBg(BuildContext context) => AppScreenColors.surface(context);

  static List<BoxShadow> cardShadow(BuildContext context) => [
    BoxShadow(
      color: AppScreenColors.shadow(context),
      blurRadius: 24,
      spreadRadius: -2,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: emerald.withValues(alpha: .04),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static List<BoxShadow> heroBtnShadow = [
    BoxShadow(
      color: emerald.withValues(alpha: .45),
      blurRadius: 20,
      spreadRadius: -4,
      offset: const Offset(0, 8),
    ),
  ];
}

// ─────────────────────────────────────────────
//  Entry widget
// ─────────────────────────────────────────────
class MosqueApp extends StatelessWidget {
  const MosqueApp({super.key});

  @override
  Widget build(BuildContext context) => const Directionality(
    textDirection: TextDirection.rtl,
    child: NearbyMosquesScreen(),
  );
}

// ─────────────────────────────────────────────
//  Model
// ─────────────────────────────────────────────
class NearbyMosque {
  NearbyMosque({
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.phone,
    this.website,
    this.openingHours,
  });

  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final String? phone;
  final String? website;
  final String? openingHours;

  double distanceKm = 0;
  List<PrayerEntry> prayerTimes = [];

  String get distanceLabel {
    if (distanceKm < 1) {
      return '${(distanceKm * 1000).round()} م';
    }
    return '${distanceKm.toStringAsFixed(1)} كم';
  }

  String get nextPrayerLabel {
    final now = DateTime.now();
    for (final p in prayerTimes) {
      if (p.time.isAfter(now)) return '${p.name} ${_fmt(p.time)}';
    }
    if (prayerTimes.isNotEmpty) {
      final next = prayerTimes.first.time.add(const Duration(days: 1));
      return '${prayerTimes.first.name} ${_fmt(next)}';
    }
    return '--';
  }

  static String _fmt(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    final suffix = t.hour < 12 ? 'ص' : 'م';
    return '$h:$m $suffix';
  }

  // Bearing from user position (degrees)
  double bearingFrom(double lat, double lon) {
    final dLon = (longitude - lon) * math.pi / 180;
    final lat1 = lat * math.pi / 180;
    final lat2 = latitude * math.pi / 180;
    final y = math.sin(dLon) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }
}

class PrayerEntry {
  const PrayerEntry(this.name, this.time);
  final String name;
  final DateTime time;
}

// ─────────────────────────────────────────────
//  Main screen
// ─────────────────────────────────────────────
class NearbyMosquesScreen extends StatefulWidget {
  const NearbyMosquesScreen({super.key});

  @override
  State<NearbyMosquesScreen> createState() => _NearbyMosquesScreenState();
}

class _NearbyMosquesScreenState extends State<NearbyMosquesScreen>
    with TickerProviderStateMixin {
  // radii in meters - grow gradually, but keep results truly nearby.
  static const _radii = [1000, 2000, 3000, 5000];
  static const _targetMosqueCount = 12;
  static const _maxMosqueCount = 30;
  static const _maxNearbyDistanceKm = 5.0;

  bool _loading = true;
  bool _openingMap = false;
  String _locationLabel = 'جاري تحديد الموقع…';
  String? _errorType;
  bool _canOpenLocationSettings = false;
  bool _canOpenAppSettings = false;

  Position? _userPosition;
  List<NearbyMosque> _allMosques = [];
  List<NearbyMosque> _filtered = [];
  String _query = '';
  _SortMode _sortMode = _SortMode.distance;

  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  late AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _initializeLocationAndFetch();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  // ── Search / sort ──────────────────────────
  void _applyFilter(String q) {
    setState(() {
      _query = q;
      _rebuild();
    });
  }

  void _rebuild() {
    var list = _allMosques.where((m) {
      if (_query.isEmpty) return true;
      return m.name.contains(_query) || m.address.contains(_query);
    }).toList();

    if (_sortMode == _SortMode.distance) {
      list.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    } else {
      list.sort((a, b) => a.name.compareTo(b.name));
    }
    _filtered = list;
  }

  // ── Location & fetch ───────────────────────
  Future<void> _initializeLocationAndFetch() async {
    final stored = await PrayerTimesService.loadStoredLocation();
    if (stored != null) {
      _userPosition = Position(
        latitude: stored.latitude,
        longitude: stored.longitude,
        timestamp: DateTime.now(),
        accuracy: 0,
        altitude: 0,
        heading: 0,
        speed: 0,
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      );
      _locationLabel = stored.displayAddress;
    }
    await _loadNearestMosques();
  }

  Future<void> _loadNearestMosques() async {
    setState(() {
      _loading = true;
      _errorType = null;
      _canOpenLocationSettings = false;
      _canOpenAppSettings = false;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return _setError(
          'location_off',
          'يرجى تشغيل خدمة الموقع',
          locationSettings: true,
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        return _setError(
          'permission',
          'يرجى تفعيل صلاحية الموقع من إعدادات التطبيق',
          appSettings: true,
        );
      }
      if (permission == LocationPermission.denied) {
        return _setError(
          'permission',
          'السماح بالموقع مطلوب لعرض أقرب المساجد',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );

      _userPosition = position;
      // العنوان والمساجد مستقلين عن بعض: نطلبهم مع بعض بدل واحد ورا التاني.
      final both = await Future.wait<dynamic>([
        _resolveAddress(position),
        _fetchNearbyMosques(position),
      ]);
      final locationText = both[0] as String;
      final mosques = both[1] as List<NearbyMosque>;

      if (!mounted) return;
      setState(() {
        _locationLabel = locationText;
        _allMosques = mosques;
        _rebuild();
        _loading = false;
      });
    } on TimeoutException {
      if (mounted) _setError('timeout', 'انتهت مهلة البحث — حاول مرة أخرى');
    } catch (e) {
      if (mounted) {
        _setError('error', 'تأكد من الاتصال بالإنترنت ثم أعد المحاولة');
      }
    }
  }

  void _setError(
    String type,
    String label, {
    bool locationSettings = false,
    bool appSettings = false,
  }) {
    if (!mounted) return;
    setState(() {
      _errorType = type;
      _locationLabel = label;
      _canOpenLocationSettings = locationSettings;
      _canOpenAppSettings = appSettings;
      _loading = false;
    });
  }

  // ── Overpass fetch ─────────────────────────
  Future<List<NearbyMosque>> _fetchNearbyMosques(Position pos) async {
    final byLocation = <String, NearbyMosque>{};

    for (final radius in _radii) {
      List<NearbyMosque> mosques;
      try {
        mosques = await _requestMosques(
          lat: pos.latitude,
          lon: pos.longitude,
          radius: radius,
        );
      } catch (_) {
        // لو دايرة فشلت وعندنا نتايج من اللي قبلها، نعرض اللي وصل
        // بدل ما نلغي البحث كله.
        if (byLocation.isEmpty) rethrow;
        break;
      }
      _enrichDistances(mosques, pos);

      for (final mosque in mosques) {
        if (mosque.distanceKm > _maxNearbyDistanceKm) continue;

        final key = _locationKey(mosque.latitude, mosque.longitude);
        final existing = byLocation[key];
        byLocation[key] = existing == null
            ? mosque
            : _chooseBetterMosque(existing, mosque);
      }

      final current = byLocation.values.toList()
        ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
      if (current.length >= _targetMosqueCount) {
        final selected = current.take(_maxMosqueCount).toList();
        _addPrayerTimes(selected);
        return selected;
      }
    }

    final result = byLocation.values.toList()
      ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    final selected = result.take(_maxMosqueCount).toList();
    _addPrayerTimes(selected);
    return selected;
  }

  // المسافة والترتيب لكل النتايج (رخيصين)، ومواقيت الصلاة للمعروض بس.
  void _enrichDistances(List<NearbyMosque> mosques, Position pos) {
    for (final m in mosques) {
      m.distanceKm =
          Geolocator.distanceBetween(
            pos.latitude,
            pos.longitude,
            m.latitude,
            m.longitude,
          ) /
          1000;
    }

    mosques.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
  }

  // حساب مواقيت الصلاة (adhan) كان بيتعمل لكل مسجد راجع من Overpass،
  // وده مئات حسابات على الـ UI thread. دلوقتي بيتعمل للمساجد اللي هتتعرض بس.
  void _addPrayerTimes(List<NearbyMosque> mosques) {
    final now = DateTime.now();
    final params = adhan.CalculationMethod.egyptian.getParameters()
      ..madhab = adhan.Madhab.shafi;

    for (final m in mosques) {
      final pt = adhan.PrayerTimes(
        adhan.Coordinates(m.latitude, m.longitude),
        adhan.DateComponents.from(now),
        params,
      );
      m.prayerTimes = [
        PrayerEntry('الفجر', pt.fajr),
        PrayerEntry('الشروق', pt.sunrise),
        PrayerEntry('الظهر', pt.dhuhr),
        PrayerEntry('العصر', pt.asr),
        PrayerEntry('المغرب', pt.maghrib),
        PrayerEntry('العشاء', pt.isha),
      ];
    }
  }

  Future<List<NearbyMosque>> _requestMosques({
    required double lat,
    required double lon,
    required int radius,
  }) async {
    // Keep the query broad enough for incomplete OSM tags, then validate locally.
    final query =
        '''
[out:json][timeout:20];
(
  nwr["amenity"="mosque"](around:$radius,$lat,$lon);
  nwr["amenity"="place_of_worship"]["religion"~"^(muslim|islam)\$",i](around:$radius,$lat,$lon);
  nwr["building"="mosque"](around:$radius,$lat,$lon);
  nwr["amenity"~"^(prayer_room|prayer_hall|prayer_space)\$"]["religion"~"^(muslim|islam)\$",i](around:$radius,$lat,$lon);
  nwr["name"~"مسجد|جامع|mosque|masjid",i](around:$radius,$lat,$lon);
  nwr["name:ar"~"مسجد|جامع"](around:$radius,$lat,$lon);
);
out center tags;
''';

    final response = await http
        .post(
          Uri.parse('https://overpass-api.de/api/interpreter'),
          headers: const {
            'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
            'User-Agent': 'MoamenApp/2.0 (contact@moamen.app)',
          },
          body: 'data=${Uri.encodeQueryComponent(query)}',
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Overpass ${response.statusCode}');
    }

    final payload = jsonDecode(utf8.decode(response.bodyBytes));
    if (payload is! Map || payload['elements'] is! List) return [];

    final seen = <String>{};
    final result = <NearbyMosque>[];

    for (final item in payload['elements'] as List) {
      if (item is! Map<String, dynamic>) continue;

      final tags = (item['tags'] is Map)
          ? Map<String, dynamic>.from(item['tags'] as Map)
          : <String, dynamic>{};

      final latLng = _extractLatLng(item);
      if (latLng == null) continue;
      if (!_looksLikeMosque(tags)) continue;

      final distanceMeters = Geolocator.distanceBetween(
        lat,
        lon,
        latLng.$1,
        latLng.$2,
      );
      if (distanceMeters > radius + 150) continue;

      // De-dupe by rounded coordinates (≈10 m precision)
      final coordKey = _locationKey(latLng.$1, latLng.$2);
      if (seen.contains(coordKey)) continue;
      seen.add(coordKey);

      result.add(
        NearbyMosque(
          name: _readName(tags),
          address: _readAddress(tags),
          latitude: latLng.$1,
          longitude: latLng.$2,
          phone: tags['contact:phone'] ?? tags['phone'],
          website: tags['contact:website'] ?? tags['website'],
          openingHours: tags['opening_hours'],
        ),
      );
    }

    return result;
  }

  String _locationKey(double lat, double lon) =>
      '${(lat * 10000).round()}_${(lon * 10000).round()}';

  NearbyMosque _chooseBetterMosque(NearbyMosque a, NearbyMosque b) {
    if (_hasUsefulName(b.name) && !_hasUsefulName(a.name)) return b;
    if (_hasUsefulAddress(b.address) && !_hasUsefulAddress(a.address)) return b;
    return a.distanceKm <= b.distanceKm ? a : b;
  }

  bool _hasUsefulName(String name) =>
      name != 'مسجد قريب' && !name.startsWith('مسجد في ');

  bool _hasUsefulAddress(String address) => address != 'العنوان غير متاح';

  bool _looksLikeMosque(Map<String, dynamic> tags) {
    final amenity = _tag(tags, 'amenity').toLowerCase();
    final building = _tag(tags, 'building').toLowerCase();
    final religion = _tag(tags, 'religion').toLowerCase();
    final name = [
      _tag(tags, 'name'),
      _tag(tags, 'name:ar'),
      _tag(tags, 'official_name'),
      _tag(tags, 'official_name:ar'),
      _tag(tags, 'alt_name'),
      _tag(tags, 'alt_name:ar'),
    ].join(' ').toLowerCase();

    final muslim = religion == 'muslim' || religion == 'islam';
    final mosqueName =
        name.contains('مسجد') ||
        name.contains('جامع') ||
        name.contains('mosque') ||
        name.contains('masjid');

    if (amenity == 'mosque' || building == 'mosque') return true;
    if (amenity == 'place_of_worship' && (muslim || mosqueName)) return true;
    if ((amenity == 'prayer_room' ||
            amenity == 'prayer_hall' ||
            amenity == 'prayer_space') &&
        muslim) {
      return true;
    }
    return mosqueName;
  }

  String _tag(Map<String, dynamic> tags, String key) =>
      tags[key]?.toString().trim() ?? '';

  (double, double)? _extractLatLng(Map<String, dynamic> el) {
    if (el['lat'] is num && el['lon'] is num) {
      return ((el['lat'] as num).toDouble(), (el['lon'] as num).toDouble());
    }
    final c = el['center'];
    if (c is Map && c['lat'] is num && c['lon'] is num) {
      return ((c['lat'] as num).toDouble(), (c['lon'] as num).toDouble());
    }
    return null;
  }

  String _readName(Map<String, dynamic> t) {
    for (final key in [
      'name:ar',
      'official_name:ar',
      'alt_name:ar',
      'short_name:ar',
      'loc_name:ar',
      'name',
      'official_name',
      'alt_name',
      'short_name',
      'loc_name',
      'old_name',
      'name:en',
      'operator:ar',
      'operator',
    ]) {
      final v = t[key]?.toString().trim();
      if (v != null && v.isNotEmpty) return v;
    }

    final area = _firstTag(t, [
      'addr:street',
      'addr:neighbourhood',
      'addr:suburb',
      'addr:quarter',
      'addr:village',
      'addr:city',
    ]);
    return area == null ? 'مسجد قريب' : 'مسجد في $area';
  }

  String _readAddress(Map<String, dynamic> t) {
    final parts = <String>[];
    for (final key in [
      'addr:housenumber',
      'addr:street',
      'addr:place',
      'addr:suburb',
      'addr:neighbourhood',
      'addr:quarter',
      'addr:village',
      'addr:city',
      'addr:state',
    ]) {
      final v = t[key]?.toString().trim();
      if (v != null && v.isNotEmpty && !parts.contains(v)) parts.add(v);
    }
    return parts.isEmpty ? 'العنوان غير متاح' : parts.join('، ');
  }

  String? _firstTag(Map<String, dynamic> tags, List<String> keys) {
    for (final key in keys) {
      final value = tags[key]?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  Future<String> _resolveAddress(Position pos) async {
    try {
      final placemarks = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );
      if (placemarks.isEmpty) return _coordStr(pos);
      final p = placemarks.first;
      final parts = [
        p.subLocality,
        p.locality,
        p.administrativeArea,
        p.country,
      ].whereType<String>().where((s) => s.isNotEmpty).toList();
      return parts.isEmpty ? _coordStr(pos) : parts.join('، ');
    } catch (_) {
      return _coordStr(pos);
    }
  }

  String _coordStr(Position p) =>
      '${p.latitude.toStringAsFixed(4)}, ${p.longitude.toStringAsFixed(4)}';

  // ── Map helpers ────────────────────────────
  Future<void> _openAllOnMap() async {
    final pos = _userPosition;
    if (pos == null) {
      _snack('تعذّر فتح الخريطة بدون موقعك');
      return;
    }
    await _launch(
      Uri.parse(
        'https://www.google.com/maps/search/mosque/@${pos.latitude},${pos.longitude},15z',
      ),
    );
  }

  Future<void> _openDirections(NearbyMosque m) async {
    final pos = _userPosition;
    final origin = pos == null
        ? ''
        : '&origin=${pos.latitude},${pos.longitude}';
    await _launch(
      Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${m.latitude},${m.longitude}$origin&travelmode=walking',
      ),
    );
  }

  Future<void> _launch(Uri uri) async {
    if (_openingMap) return;
    setState(() => _openingMap = true);
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        _snack('تعذّر فتح الخريطة');
      }
    } catch (_) {
      _snack('تعذّر فتح الخريطة');
    } finally {
      if (mounted) setState(() => _openingMap = false);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, textDirection: TextDirection.rtl),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: _DS.ink(context),
      ),
    );
  }

  void _openMosqueDetail(NearbyMosque mosque) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MosqueDetailSheet(
        mosque: mosque,
        onNavigate: () => _openDirections(mosque),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  Build
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _DS.sand(context),
        body: RefreshIndicator(
          color: _DS.emerald,
          displacement: 120,
          onRefresh: _loadNearestMosques,
          child: CustomScrollView(
            controller: _scrollCtrl,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              _HeroHeader(
                locationLabel: _locationLabel,
                totalCount: _allMosques.length,
                onRefresh: _loadNearestMosques,
              ),
              if (!_loading && _errorType == null && _allMosques.isNotEmpty)
                SliverToBoxAdapter(child: _buildSearchAndFilter()),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                sliver: _buildBodySliver(),
              ),
            ],
          ),
        ),
        floatingActionButton: _buildFAB(),
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          // Search bar
          Container(
            decoration: BoxDecoration(
              color: _DS.cardBg(context),
              borderRadius: BorderRadius.circular(16),
              boxShadow: _DS.cardShadow(context),
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _applyFilter,
              textDirection: TextDirection.rtl,
              style: GoogleFonts.notoKufiArabic(
                fontSize: 14,
                color: _DS.ink(context),
              ),
              decoration: InputDecoration(
                hintText: 'ابحث عن مسجد…',
                hintStyle: GoogleFonts.notoKufiArabic(
                  color: _DS.muted(context),
                  fontSize: 14,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: _DS.muted(context),
                  size: 22,
                ),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          color: _DS.muted(context),
                          size: 20,
                        ),
                        onPressed: () {
                          _searchCtrl.clear();
                          _applyFilter('');
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
          ).animate().fadeIn(duration: 350.ms).slideY(begin: .15, end: 0),

          const SizedBox(height: 12),

          // Sort chips
          Row(
            children: [
              _SortChip(
                label: 'الأقرب أولاً',
                icon: Icons.near_me_rounded,
                selected: _sortMode == _SortMode.distance,
                onTap: () => setState(() {
                  _sortMode = _SortMode.distance;
                  _rebuild();
                }),
              ),
              const SizedBox(width: 8),
              _SortChip(
                label: 'ترتيب أبجدي',
                icon: Icons.sort_by_alpha_rounded,
                selected: _sortMode == _SortMode.name,
                onTap: () => setState(() {
                  _sortMode = _SortMode.name;
                  _rebuild();
                }),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _DS.emeraldSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_filtered.length} مسجد',
                  style: GoogleFonts.notoKufiArabic(
                    fontSize: 12,
                    color: _DS.emeraldDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ).animate().fadeIn(delay: 100.ms, duration: 350.ms),
        ],
      ),
    );
  }

  Widget _buildBodySliver() {
    if (_loading) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: _LoadingPulse(ctrl: _pulseCtrl)),
      );
    }

    if (_errorType != null) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _ErrorState(
          errorType: _errorType!,
          canOpenLocationSettings: _canOpenLocationSettings,
          canOpenAppSettings: _canOpenAppSettings,
          onRetry: _loadNearestMosques,
          onOpenLocationSettings: Geolocator.openLocationSettings,
          onOpenAppSettings: Geolocator.openAppSettings,
        ),
      );
    }

    if (_filtered.isEmpty && _query.isNotEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.search_off_rounded,
                size: 56,
                color: _DS.muted(context),
              ),
              const SizedBox(height: 16),
              Text(
                'لا توجد نتائج لـ "$_query"',
                style: GoogleFonts.notoKufiArabic(
                  fontSize: 15,
                  color: _DS.inkLight(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_filtered.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _ErrorState(
          errorType: 'empty',
          canOpenLocationSettings: false,
          canOpenAppSettings: false,
          onRetry: _loadNearestMosques,
          onOpenLocationSettings: Geolocator.openLocationSettings,
          onOpenAppSettings: Geolocator.openAppSettings,
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, i) =>
            _MosqueCard(
                  rank: i + 1,
                  mosque: _filtered[i],
                  userPos: _userPosition,
                  onNavigate: () => _openDirections(_filtered[i]),
                  onDetails: () => _openMosqueDetail(_filtered[i]),
                )
                .animate()
                .fadeIn(delay: (i * 40).ms, duration: 400.ms)
                .slideY(begin: .08, end: 0, curve: Curves.easeOut),
        childCount: _filtered.length,
      ),
    );
  }

  Widget? _buildFAB() {
    if (_loading || _allMosques.isEmpty) return null;
    return FloatingActionButton.extended(
      onPressed: _openAllOnMap,
      backgroundColor: _DS.emerald,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      icon: const Icon(Icons.map_rounded, color: Colors.white, size: 20),
      label: Text(
        'عرض على الخريطة',
        style: GoogleFonts.notoKufiArabic(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    ).animate().scale(
      delay: 600.ms,
      duration: 400.ms,
      curve: Curves.elasticOut,
    );
  }
}

// ─────────────────────────────────────────────
//  Hero Header (SliverAppBar style)
// ─────────────────────────────────────────────
class _HeroHeader extends StatelessWidget {
  const _HeroHeader({
    required this.locationLabel,
    required this.totalCount,
    required this.onRefresh,
  });

  final String locationLabel;
  final int totalCount;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return SliverToBoxAdapter(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_DS.emeraldDeep, _DS.emeraldDark, _DS.emerald],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
        ),
        child: Stack(
          children: [
            // Decorative mosque silhouette
            Positioned(
              left: -20,
              top: top,
              child: Opacity(
                opacity: 0.06,
                child: Icon(Icons.mosque, size: 220, color: Colors.white),
              ),
            ),
            // Geometric circle accent
            Positioned(
              right: -40,
              bottom: -20,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .06),
                    width: 40,
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top row
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  Navigator.of(context).maybePop();
                                },
                                child: Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  size: 18,
                                  color: Colors.white.withValues(alpha: .9),
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                    'المساجد القريبة',
                                    style: GoogleFonts.notoKufiArabic(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w200,
                                      color: Colors.white,
                                      height: 1.2,
                                    ),
                                  )
                                  .animate()
                                  .fadeIn(duration: 500.ms)
                                  .slideX(begin: -.05, end: 0),
                              if (totalCount > 0)
                                Text(
                                  'وجدنا $totalCount مسجدًا حولك',
                                  style: GoogleFonts.notoKufiArabic(
                                    fontSize: 13,
                                    color: _DS.emeraldMid,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ).animate().fadeIn(
                                  delay: 200.ms,
                                  duration: 400.ms,
                                ),
                            ],
                          ),
                        ),
                        // Refresh button
                        _CircleBtn(
                          icon: Icons.my_location_rounded,
                          onTap: onRefresh,
                          tooltip: 'تحديث الموقع',
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Location card
                    Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .15),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: .15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.location_on_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'موقعك الحالي',
                                      style: GoogleFonts.notoKufiArabic(
                                        fontSize: 11,
                                        color: _DS.emeraldMid,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: .3,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      locationLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.notoKufiArabic(
                                        fontSize: 14,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        )
                        .animate()
                        .fadeIn(delay: 150.ms, duration: 500.ms)
                        .slideY(begin: .1, end: 0),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Mosque card
// ─────────────────────────────────────────────
class _MosqueCard extends StatelessWidget {
  const _MosqueCard({
    required this.rank,
    required this.mosque,
    required this.userPos,
    required this.onNavigate,
    required this.onDetails,
  });

  final int rank;
  final NearbyMosque mosque;
  final Position? userPos;
  final VoidCallback onNavigate;
  final VoidCallback onDetails;

  Color get _rankColor {
    if (rank == 1) return const Color(0xFFF59E0B);
    if (rank == 2) return const Color(0xFF94A3B8);
    if (rank == 3) return const Color(0xFFB45309);
    return _DS.emerald;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onDetails,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: _DS.cardBg(context),
          borderRadius: BorderRadius.circular(24),
          boxShadow: _DS.cardShadow(context),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onDetails,
            borderRadius: BorderRadius.circular(24),
            splashColor: _DS.emerald.withValues(alpha: .08),
            highlightColor: _DS.emeraldSoft.withValues(alpha: .4),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Row 1: rank + info + distance
                  Row(
                    children: [
                      // Rank badge
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: _rankColor.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _rankColor.withValues(alpha: .25),
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            '$rank',
                            style: GoogleFonts.notoKufiArabic(
                              color: _rankColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      // Name + address
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mosque.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.notoKufiArabic(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: _DS.ink(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.place_outlined,
                                  size: 13,
                                  color: _DS.muted(context),
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    mosque.address,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.notoKufiArabic(
                                      fontSize: 12,
                                      color: _DS.muted(context),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Distance badge
                      _DistanceBadge(km: mosque.distanceKm),
                    ],
                  ),

                  const SizedBox(height: 14),
                  Divider(height: 1, color: _DS.divider(context)),
                  const SizedBox(height: 14),

                  // Row 2: next prayer + navigate btn
                  Row(
                    children: [
                      // Next prayer
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _DS.amberSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.access_time_filled_rounded,
                                size: 15,
                                color: _DS.amber,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'الصلاة القادمة',
                                    style: GoogleFonts.notoKufiArabic(
                                      fontSize: 10,
                                      color: _DS.muted(context),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    mosque.nextPrayerLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.notoKufiArabic(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: _DS.inkLight(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Details chip
                      _SmallChip(
                        label: 'التفاصيل',
                        icon: Icons.info_outline_rounded,
                        color: _DS.sky,
                        onTap: onDetails,
                      ),
                      const SizedBox(width: 6),
                      // Navigate chip
                      _SmallChip(
                        label: 'توجيه',
                        icon: Icons.navigation_rounded,
                        color: _DS.emerald,
                        onTap: onNavigate,
                        filled: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Mosque detail bottom sheet
// ─────────────────────────────────────────────
class _MosqueDetailSheet extends StatelessWidget {
  const _MosqueDetailSheet({required this.mosque, required this.onNavigate});

  final NearbyMosque mosque;
  final VoidCallback onNavigate;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: .72,
      maxChildSize: .95,
      minChildSize: .4,
      expand: false,
      builder: (_, ctrl) => Container(
        decoration: BoxDecoration(
          color: _DS.cardBg(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          children: [
            // Drag handle
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _DS.divider(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                controller: ctrl,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                children: [
                  // Mosque icon + name
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_DS.emeraldDeep, _DS.emerald],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.mosque,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mosque.name,
                              style: GoogleFonts.notoKufiArabic(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: _DS.ink(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            _DistanceBadge(km: mosque.distanceKm),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Address
                  _InfoRow(
                    icon: Icons.location_on_rounded,
                    label: 'العنوان',
                    value: mosque.address,
                    iconColor: _DS.rose,
                  ),

                  if (mosque.phone != null)
                    _InfoRow(
                      icon: Icons.phone_rounded,
                      label: 'الهاتف',
                      value: mosque.phone!,
                      iconColor: _DS.sky,
                    ),

                  if (mosque.openingHours != null)
                    _InfoRow(
                      icon: Icons.schedule_rounded,
                      label: 'ساعات العمل',
                      value: mosque.openingHours!,
                      iconColor: _DS.amber,
                    ),

                  if (mosque.website != null)
                    _InfoRow(
                      icon: Icons.language_rounded,
                      label: 'الموقع الإلكتروني',
                      value: mosque.website!,
                      iconColor: _DS.emerald,
                    ),

                  const SizedBox(height: 24),

                  // Prayer times grid
                  if (mosque.prayerTimes.isNotEmpty) ...[
                    Text(
                      'مواقيت الصلاة',
                      style: GoogleFonts.notoKufiArabic(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: _DS.ink(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _PrayerTimesGrid(prayers: mosque.prayerTimes),
                    const SizedBox(height: 24),
                  ],

                  // Coordinates
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _DS.sand(context),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _DS.divider(context)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.my_location_rounded,
                          size: 16,
                          color: _DS.emerald,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${mosque.latitude.toStringAsFixed(5)}, '
                          '${mosque.longitude.toStringAsFixed(5)}',
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 12,
                            color: _DS.inkLight(context),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Navigate button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        onNavigate();
                      },
                      icon: const Icon(
                        Icons.navigation_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      label: Text(
                        'الاتجاهات',
                        style: GoogleFonts.notoKufiArabic(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _DS.emerald,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        shadowColor: Colors.transparent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Prayer times grid widget
// ─────────────────────────────────────────────
class _PrayerTimesGrid extends StatelessWidget {
  const _PrayerTimesGrid({required this.prayers});
  final List<PrayerEntry> prayers;

  static final _prayerIcons = <String, IconData>{
    'الفجر': Icons.wb_twilight_rounded,
    'الشروق': Icons.wb_sunny_outlined,
    'الظهر': Icons.wb_sunny_rounded,
    'العصر': Icons.light_mode_rounded,
    'المغرب': Icons.nightlight_round,
    'العشاء': Icons.bedtime_rounded,
  };

  static final _prayerColors = <String, Color>{
    'الفجر': const Color(0xFF6366F1),
    'الشروق': const Color(0xFFF97316),
    'الظهر': const Color(0xFFF59E0B),
    'العصر': const Color(0xFF10B981),
    'المغرب': const Color(0xFFEC4899),
    'العشاء': const Color(0xFF8B5CF6),
  };

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.3,
      ),
      itemCount: prayers.length,
      itemBuilder: (_, i) {
        final p = prayers[i];
        final isNext =
            p.time.isAfter(now) &&
            (i == 0 || !prayers[i - 1].time.isAfter(now));
        final color = _prayerColors[p.name] ?? _DS.emerald;

        return Container(
          decoration: BoxDecoration(
            color: isNext ? color.withValues(alpha: .12) : _DS.sand(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isNext
                  ? color.withValues(alpha: .35)
                  : _DS.divider(context),
              width: isNext ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _prayerIcons[p.name] ?? Icons.access_time_rounded,
                size: 18,
                color: isNext ? color : _DS.muted(context),
              ),
              const SizedBox(height: 4),
              Text(
                p.name,
                style: GoogleFonts.notoKufiArabic(
                  fontSize: 11,
                  color: isNext ? color : _DS.inkLight(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                NearbyMosque._fmt(p.time),
                style: GoogleFonts.notoKufiArabic(
                  fontSize: 11,
                  color: isNext ? color : _DS.muted(context),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
//  Small reusable widgets
// ─────────────────────────────────────────────
class _DistanceBadge extends StatelessWidget {
  const _DistanceBadge({required this.km});
  final double km;

  Color get _color {
    if (km < 0.5) return _DS.emerald;
    if (km < 1.5) return _DS.sky;
    return _DS.amber;
  }

  @override
  Widget build(BuildContext context) {
    final label = km < 1
        ? '${(km * 1000).round()} م'
        : '${km.toStringAsFixed(1)} كم';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _color.withValues(alpha: .25), width: 1),
      ),
      child: Text(
        label,
        style: GoogleFonts.notoKufiArabic(
          color: _color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SmallChip extends StatelessWidget {
  const _SmallChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: filled ? color : color.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(12),
          boxShadow: filled ? _DS.heroBtnShadow : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: filled ? Colors.white : color),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.notoKufiArabic(
                fontSize: 12,
                color: filled ? Colors.white : color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  const _CircleBtn({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.white.withValues(alpha: .2),
              width: 1,
            ),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? _DS.emerald : _DS.cardBg(context),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? _DS.emerald : _DS.divider(context),
            width: 1.5,
          ),
          boxShadow: selected ? _DS.heroBtnShadow : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? Colors.white : _DS.muted(context),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: GoogleFonts.notoKufiArabic(
                fontSize: 12,
                color: selected ? Colors.white : _DS.inkLight(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.notoKufiArabic(
                    fontSize: 11,
                    color: _DS.muted(context),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.notoKufiArabic(
                    fontSize: 13,
                    color: _DS.inkLight(context),
                    fontWeight: FontWeight.w600,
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

// ─────────────────────────────────────────────
//  Loading animation
// ─────────────────────────────────────────────
class _LoadingPulse extends StatelessWidget {
  const _LoadingPulse({required this.ctrl});
  final AnimationController ctrl;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ctrl,
      builder: (_, __) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 80 + ctrl.value * 20,
                height: 80 + ctrl.value * 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _DS.emerald.withValues(alpha: .05 * (1 - ctrl.value)),
                ),
              ),
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _DS.emeraldSoft,
                ),
                child: Icon(Icons.mosque, color: _DS.emerald, size: 32),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'جاري البحث عن المساجد القريبة…',
            style: GoogleFonts.notoKufiArabic(
              fontSize: 14,
              color: _DS.inkLight(context),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'قد يستغرق هذا بضع ثوان',
            style: GoogleFonts.notoKufiArabic(
              fontSize: 12,
              color: _DS.muted(context),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Error state
// ─────────────────────────────────────────────
class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.errorType,
    required this.canOpenLocationSettings,
    required this.canOpenAppSettings,
    required this.onRetry,
    required this.onOpenLocationSettings,
    required this.onOpenAppSettings,
  });

  final String errorType;
  final bool canOpenLocationSettings;
  final bool canOpenAppSettings;
  final Future<void> Function() onRetry;
  final Future<void> Function() onOpenLocationSettings;
  final Future<void> Function() onOpenAppSettings;

  @override
  Widget build(BuildContext context) {
    late String title, subtitle;
    late IconData icon;
    late Color color;

    switch (errorType) {
      case 'location_off':
        title = 'الموقع (GPS) مغلق';
        subtitle = 'يرجى تفعيل خدمة الموقع للمتابعة';
        icon = Icons.location_off_rounded;
        color = _DS.rose;
        break;
      case 'permission':
        title = 'صلاحية الموقع مطلوبة';
        subtitle = 'نحتاج إذنك لعرض المساجد القريبة';
        icon = Icons.security_rounded;
        color = _DS.amber;
        break;
      case 'empty':
        title = 'لا توجد مساجد قريبة';
        subtitle = 'لم نجد مساجد في نطاق 5 كم حولك';
        icon = Icons.search_off_rounded;
        color = _DS.muted(context);
        break;
      case 'timeout':
        title = 'انتهت مهلة البحث';
        subtitle = 'تحقق من اتصالك وأعد المحاولة';
        icon = Icons.timer_off_rounded;
        color = _DS.sky;
        break;
      default:
        title = 'خطأ غير متوقع';
        subtitle = 'تأكد من الاتصال بالإنترنت ثم أعد المحاولة';
        icon = Icons.error_outline_rounded;
        color = _DS.rose;
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: color.withValues(alpha: .1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 52),
            ).animate().scale(duration: 500.ms, curve: Curves.elasticOut),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.notoKufiArabic(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: _DS.ink(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.notoKufiArabic(
                fontSize: 13,
                color: _DS.muted(context),
                height: 1.6,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(
                'إعادة المحاولة',
                style: GoogleFonts.notoKufiArabic(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _DS.emerald,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            if (canOpenLocationSettings) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: onOpenLocationSettings,
                icon: const Icon(Icons.gps_fixed_rounded, size: 16),
                label: Text(
                  'فتح إعدادات الموقع',
                  style: GoogleFonts.notoKufiArabic(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _DS.emerald,
                  side: const BorderSide(color: _DS.emerald, width: 1.5),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
            if (canOpenAppSettings) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: onOpenAppSettings,
                icon: const Icon(Icons.settings_rounded, size: 16),
                label: Text(
                  'فتح إعدادات التطبيق',
                  style: GoogleFonts.notoKufiArabic(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _DS.emerald,
                  side: const BorderSide(color: _DS.emerald, width: 1.5),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Enums
// ─────────────────────────────────────────────
enum _SortMode { distance, name }
