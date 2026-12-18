import 'package:adhan/adhan.dart' as adhan;
import 'package:hijri/hijri_calendar.dart';
import 'package:moamen_app/location_allow.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PrayerTimeType { fajr, sunrise, dhuhr, asr, maghrib, isha }

class StoredPrayerLocation {
  const StoredPrayerLocation({
    required this.latitude,
    required this.longitude,
    required this.address,
  });

  final double latitude;
  final double longitude;
  final String address;

  String get displayAddress {
    final value = address.trim();
    if (value.isEmpty) {
      return '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
    }
    return value;
  }
}

class PrayerTimeItem {
  const PrayerTimeItem({
    required this.type,
    required this.nameAr,
    required this.emoji,
    required this.time,
    this.isSunrise = false,
  });

  final PrayerTimeType type;
  final String nameAr;
  final String emoji;
  final DateTime time;
  final bool isSunrise;
}

class DailyPrayerTimes {
  const DailyPrayerTimes({
    required this.location,
    required this.date,
    required this.items,
    required this.nextPrayer,
    required this.remainingToNext,
    required this.progressToNext,
    this.previousPrayerTime,
  });

  final StoredPrayerLocation location;
  final DateTime date;
  final List<PrayerTimeItem> items;
  final PrayerTimeItem nextPrayer;
  final Duration remainingToNext;
  final double progressToNext;

  /// وقت الصلاة اللي قبل الصلاة الجاية. محفوظ عشان تحديث العدّاد
  /// ما يحتاجش يعيد حساب المواقيت من الأول.
  final DateTime? previousPrayerTime;

  PrayerTimeItem itemFor(PrayerTimeType type) {
    return items.firstWhere((item) => item.type == type);
  }
}

class PrayerTimesService {
  const PrayerTimesService._();

  static StoredPrayerLocation? _cachedLocation;
  static DailyPrayerTimes? _cachedTodayTimes;

  static void clearCache() {
    _cachedLocation = null;
    _cachedTodayTimes = null;
  }

  static DailyPrayerTimes? getCachedToday({DateTime? now}) {
    final referenceTime = now ?? DateTime.now();
    final cached = _cachedTodayTimes;
    if (cached != null) {
      final isSameDay =
          cached.date.year == referenceTime.year &&
          cached.date.month == referenceTime.month &&
          cached.date.day == referenceTime.day;
      final isBeforeNextPrayer = referenceTime.isBefore(cached.nextPrayer.time);
      final isFresh =
          referenceTime.difference(cached.date).inSeconds.abs() < 2;
      if (isSameDay && isBeforeNextPrayer && isFresh) {
        return cached;
      }
    }
    final location = _cachedLocation;
    if (location != null) {
      final times = buildForLocation(location, now: referenceTime);
      if (now == null) {
        _cachedTodayTimes = times;
      }
      return times;
    }
    return null;
  }

  static Future<DailyPrayerTimes?> loadToday({DateTime? now}) async {
    final location = await loadStoredLocation();
    if (location == null) return null;

    final times = buildForLocation(location, now: now);
    if (now == null) {
      _cachedTodayTimes = times;
    }
    return times;
  }

  static Future<StoredPrayerLocation?> loadStoredLocation() async {
    if (_cachedLocation != null) return _cachedLocation;

    final prefs = await SharedPreferences.getInstance();
    final latitude = prefs.getDouble(userLocationLatitudeKey);
    final longitude = prefs.getDouble(userLocationLongitudeKey);

    if (latitude == null || longitude == null) {
      return null;
    }

    _cachedLocation = StoredPrayerLocation(
      latitude: latitude,
      longitude: longitude,
      address: prefs.getString(userLocationAddressKey) ?? '',
    );
    return _cachedLocation;
  }

  static DailyPrayerTimes buildForLocation(
    StoredPrayerLocation location, {
    DateTime? now,
  }) {
    final referenceTime = now ?? DateTime.now();
    final todayItems = _itemsForDate(location, referenceTime);
    final nextPrayer = _nextPrayerFor(location, todayItems, referenceTime);
    final previousPrayerTime = _previousPrayerTimeFor(
      location,
      todayItems,
      referenceTime,
    );
    final remaining = _positiveDuration(
      nextPrayer.time.difference(referenceTime),
    );
    final totalSpan = nextPrayer.time.difference(previousPrayerTime);
    final elapsed = referenceTime.difference(previousPrayerTime);
    final progress = totalSpan.inSeconds <= 0
        ? 0.0
        : (elapsed.inSeconds / totalSpan.inSeconds).clamp(0.0, 1.0);

    return DailyPrayerTimes(
      location: location,
      date: referenceTime,
      items: todayItems,
      nextPrayer: nextPrayer,
      remainingToNext: remaining,
      progressToNext: progress,
      previousPrayerTime: previousPrayerTime,
    );
  }

  /// نفس ناتج [buildForLocation] بالظبط، لكن من غير إعادة حساب مواقيت اليوم:
  /// بيستخدم الأوقات المحسوبة قبل كده وبيحدّث المتبقي ونسبة التقدم بس.
  /// بيرجع للحساب الكامل لو اليوم اتغير أو الصلاة الجاية عدّت.
  static DailyPrayerTimes refresh(DailyPrayerTimes base, {DateTime? now}) {
    final referenceTime = now ?? DateTime.now();
    final previous = base.previousPrayerTime;

    final sameDay = base.date.year == referenceTime.year &&
        base.date.month == referenceTime.month &&
        base.date.day == referenceTime.day;

    if (!sameDay ||
        previous == null ||
        !referenceTime.isBefore(base.nextPrayer.time)) {
      return buildForLocation(base.location, now: referenceTime);
    }

    final next = base.nextPrayer;
    final remaining = _positiveDuration(next.time.difference(referenceTime));
    final totalSpan = next.time.difference(previous);
    final elapsed = referenceTime.difference(previous);
    final progress = totalSpan.inSeconds <= 0
        ? 0.0
        : (elapsed.inSeconds / totalSpan.inSeconds).clamp(0.0, 1.0).toDouble();

    return DailyPrayerTimes(
      location: base.location,
      date: referenceTime,
      items: base.items,
      nextPrayer: next,
      remainingToNext: remaining,
      progressToNext: progress,
      previousPrayerTime: previous,
    );
  }

  static List<PrayerTimeItem> _itemsForDate(
    StoredPrayerLocation location,
    DateTime date,
  ) {
    final coordinates = adhan.Coordinates(
      location.latitude,
      location.longitude,
    );
    final params = adhan.CalculationMethod.egyptian.getParameters()
      ..madhab = adhan.Madhab.shafi;
    final prayerTimes = adhan.PrayerTimes(
      coordinates,
      adhan.DateComponents.from(date),
      params,
    );

    return [
      PrayerTimeItem(
        type: PrayerTimeType.fajr,
        nameAr: 'الفجر',
        emoji: '🌄',
        time: prayerTimes.fajr,
      ),
      PrayerTimeItem(
        type: PrayerTimeType.sunrise,
        nameAr: 'الشروق',
        emoji: '☀️',
        time: prayerTimes.sunrise,
        isSunrise: true,
      ),
      PrayerTimeItem(
        type: PrayerTimeType.dhuhr,
        nameAr: 'الظهر',
        emoji: '⛅',
        time: prayerTimes.dhuhr,
      ),
      PrayerTimeItem(
        type: PrayerTimeType.asr,
        nameAr: 'العصر',
        emoji: '🌤️',
        time: prayerTimes.asr,
      ),
      PrayerTimeItem(
        type: PrayerTimeType.maghrib,
        nameAr: 'المغرب',
        emoji: '🌆',
        time: prayerTimes.maghrib,
      ),
      PrayerTimeItem(
        type: PrayerTimeType.isha,
        nameAr: 'العشاء',
        emoji: '🌙',
        time: prayerTimes.isha,
      ),
    ];
  }

  static PrayerTimeItem _nextPrayerFor(
    StoredPrayerLocation location,
    List<PrayerTimeItem> todayItems,
    DateTime now,
  ) {
    for (final item in todayItems) {
      if (item.time.isAfter(now)) {
        return item;
      }
    }

    return _itemsForDate(location, now.add(const Duration(days: 1))).first;
  }

  static DateTime _previousPrayerTimeFor(
    StoredPrayerLocation location,
    List<PrayerTimeItem> todayItems,
    DateTime now,
  ) {
    PrayerTimeItem? previous;
    for (final item in todayItems) {
      if (item.time.isAfter(now)) break;
      previous = item;
    }

    if (previous != null) {
      return previous.time;
    }

    return _itemsForDate(
      location,
      now.subtract(const Duration(days: 1)),
    ).last.time;
  }

  static Duration _positiveDuration(Duration duration) {
    if (duration.isNegative) return Duration.zero;
    return duration;
  }

  static String formatTime(DateTime time) {
    final hour12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final hour = hour12.toString();
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  static String formatDurationClock(Duration duration) {
    final value = _positiveDuration(duration);
    final hours = value.inHours.toString().padLeft(2, '0');
    final minutes = (value.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  static String formatDurationShort(Duration duration) {
    final value = _positiveDuration(duration);
    final hours = value.inHours;
    final minutes = value.inMinutes % 60;

    if (hours > 0 && minutes > 0) {
      return '$hours ساعة و $minutes دقيقة';
    }
    if (hours > 0) {
      return '$hours ساعة';
    }
    if (minutes > 0) {
      return '$minutes دقيقة';
    }
    return 'أقل من دقيقة';
  }

  static String weekdayName(DateTime date) {
    const weekdays = {
      DateTime.saturday: 'السبت',
      DateTime.sunday: 'الأحد',
      DateTime.monday: 'الاثنين',
      DateTime.tuesday: 'الثلاثاء',
      DateTime.wednesday: 'الأربعاء',
      DateTime.thursday: 'الخميس',
      DateTime.friday: 'الجمعة',
    };

    return weekdays[date.weekday] ?? '';
  }

  static String gregorianDateText(DateTime date) {
    const months = [
      '',
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];

    return '${date.day} ${months[date.month]} ${date.year}';
  }

  static String hijriDateText(DateTime date) {
    const months = [
      '',
      'محرم',
      'صفر',
      'ربيع الأول',
      'ربيع الثاني',
      'جمادى الأولى',
      'جمادى الآخرة',
      'رجب',
      'شعبان',
      'رمضان',
      'شوال',
      'ذو القعدة',
      'ذو الحجة',
    ];
    final hijri = HijriCalendar.fromDate(date);

    return '${hijri.hDay} ${months[hijri.hMonth]} ${hijri.hYear} هـ';
  }
}
