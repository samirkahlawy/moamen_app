import 'package:flutter_test/flutter_test.dart';
import 'package:moamen_app/location_allow.dart';
import 'package:moamen_app/prayer_times_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    PrayerTimesService.clearCache();
  });

  test('getCachedToday and loadToday update next prayer across Asr -> Maghrib -> Isha', () async {
    SharedPreferences.setMockInitialValues({
      userLocationLatitudeKey: 30.0444,
      userLocationLongitudeKey: 31.2357,
      userLocationAddressKey: 'القاهرة',
    });

    final day = DateTime(2026, 12, 17);
    final baseline = PrayerTimesService.buildForLocation(
      const StoredPrayerLocation(
        latitude: 30.0444,
        longitude: 31.2357,
        address: 'القاهرة',
      ),
      now: day,
    );

    final asrTime = baseline.itemFor(PrayerTimeType.asr).time;
    final maghribTime = baseline.itemFor(PrayerTimeType.maghrib).time;
    final ishaTime = baseline.itemFor(PrayerTimeType.isha).time;

    // 1. Open before Maghrib (right after Asr) -> next prayer should be Maghrib.
    final atAsr = await PrayerTimesService.loadToday(
      now: asrTime.add(const Duration(minutes: 5)),
    );
    expect(atAsr, isNotNull);
    expect(atAsr!.nextPrayer.type, PrayerTimeType.maghrib);

    // 2. Same day, after Maghrib arrives -> cached call must transition to Isha.
    final afterMaghrib = PrayerTimesService.getCachedToday(
      now: maghribTime.add(const Duration(minutes: 2)),
    );
    expect(afterMaghrib, isNotNull);
    expect(afterMaghrib!.nextPrayer.type, PrayerTimeType.isha);

    // 3. After Isha -> next prayer should be tomorrow's Fajr.
    final afterIsha = await PrayerTimesService.loadToday(
      now: ishaTime.add(const Duration(minutes: 10)),
    );
    expect(afterIsha, isNotNull);
    expect(afterIsha!.nextPrayer.type, PrayerTimeType.fajr);
  });
}
