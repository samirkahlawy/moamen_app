package com.samirkahlawy.moamenpro

import android.content.Context
import com.batoulapps.adhan.CalculationMethod
import com.batoulapps.adhan.Coordinates
import com.batoulapps.adhan.Madhab
import com.batoulapps.adhan.PrayerTimes
import com.batoulapps.adhan.data.DateComponents
import java.text.SimpleDateFormat
import java.time.chrono.HijrahDate
import java.time.format.DateTimeFormatter
import java.util.*

class PrayerTimesCalculator(private val context: Context) {

    data class PrayerInfo(
        val name: String,
        val time: Date,
        val formattedTime: String,
        val isNext: Boolean = false,
        val key: String
    )

    data class StoredLocation(
        val latitude: Double,
        val longitude: Double,
        val address: String
    )

    private fun getDoubleFromPref(prefs: android.content.SharedPreferences, key: String): Double? {
        try {
            val rawValue = prefs.getString(key, null)
            if (rawValue != null) {
                val prefix = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBEb3VibGUu"
                return if (rawValue.startsWith(prefix)) {
                    rawValue.substring(prefix.length).toDoubleOrNull()
                } else {
                    rawValue.toDoubleOrNull()
                }
            }
        } catch (e: Exception) {
            // ignore
        }

        try {
            val floatValue = prefs.getFloat(key, Float.MIN_VALUE)
            if (floatValue != Float.MIN_VALUE) {
                return floatValue.toDouble()
            }
        } catch (e: Exception) {
            // ignore
        }

        try {
            val longValue = prefs.getLong(key, Long.MIN_VALUE)
            if (longValue != Long.MIN_VALUE) {
                return java.lang.Double.longBitsToDouble(longValue)
            }
        } catch (e: Exception) {
            // ignore
        }

        return null
    }

    fun getStoredLocation(): StoredLocation? {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val lat = getDoubleFromPref(prefs, "flutter.user_location_latitude") ?: return null
        val lng = getDoubleFromPref(prefs, "flutter.user_location_longitude") ?: return null
        val address = prefs.getString("flutter.user_location_address", "") ?: ""
        return StoredLocation(lat, lng, address)
    }

    fun getPrayerTimesForDate(location: StoredLocation, date: Date): PrayerTimes {
        val coordinates = Coordinates(location.latitude, location.longitude)
        val calendar = Calendar.getInstance()
        calendar.time = date
        val dateComponents = DateComponents(
            calendar.get(Calendar.YEAR),
            calendar.get(Calendar.MONTH) + 1, // Calendar.MONTH is 0-indexed, DateComponents is 1-indexed
            calendar.get(Calendar.DAY_OF_MONTH)
        )
        val params = CalculationMethod.EGYPTIAN.parameters
        params.madhab = Madhab.SHAFI
        return PrayerTimes(coordinates, dateComponents, params)
    }

    fun getPrayerList(prayerTimes: PrayerTimes, nextPrayerKey: String?): List<PrayerInfo> {
        val list = mutableListOf<PrayerInfo>()
        list.add(PrayerInfo("الفجر", prayerTimes.fajr, formatTime12(prayerTimes.fajr), nextPrayerKey == "fajr", "fajr"))
        list.add(PrayerInfo("الشروق", prayerTimes.sunrise, formatTime12(prayerTimes.sunrise), nextPrayerKey == "sunrise", "sunrise"))
        list.add(PrayerInfo("الظهر", prayerTimes.dhuhr, formatTime12(prayerTimes.dhuhr), nextPrayerKey == "dhuhr", "dhuhr"))
        list.add(PrayerInfo("العصر", prayerTimes.asr, formatTime12(prayerTimes.asr), nextPrayerKey == "asr", "asr"))
        list.add(PrayerInfo("المغرب", prayerTimes.maghrib, formatTime12(prayerTimes.maghrib), nextPrayerKey == "maghrib", "maghrib"))
        list.add(PrayerInfo("العشاء", prayerTimes.isha, formatTime12(prayerTimes.isha), nextPrayerKey == "isha", "isha"))
        return list
    }

    fun formatTime12(date: Date): String {
        val cal = Calendar.getInstance()
        cal.time = date
        val hour24 = cal.get(Calendar.HOUR_OF_DAY)
        val hour12 = if (hour24 % 12 == 0) 12 else hour24 % 12
        val minute = String.format(Locale.US, "%02d", cal.get(Calendar.MINUTE))
        
        // Add AM/PM indicator in Arabic (ص / م)
        val period = if (hour24 < 12) "ص" else "م"
        return "$hour12:$minute $period"
    }

    fun getNextPrayer(prayerTimes: PrayerTimes, now: Date, location: StoredLocation): PrayerInfo {
        if (now.before(prayerTimes.fajr)) return PrayerInfo("الفجر", prayerTimes.fajr, formatTime12(prayerTimes.fajr), true, "fajr")
        if (now.before(prayerTimes.sunrise)) return PrayerInfo("الشروق", prayerTimes.sunrise, formatTime12(prayerTimes.sunrise), true, "sunrise")
        if (now.before(prayerTimes.dhuhr)) return PrayerInfo("الظهر", prayerTimes.dhuhr, formatTime12(prayerTimes.dhuhr), true, "dhuhr")
        if (now.before(prayerTimes.asr)) return PrayerInfo("العصر", prayerTimes.asr, formatTime12(prayerTimes.asr), true, "asr")
        if (now.before(prayerTimes.maghrib)) return PrayerInfo("المغرب", prayerTimes.maghrib, formatTime12(prayerTimes.maghrib), true, "maghrib")
        if (now.before(prayerTimes.isha)) return PrayerInfo("العشاء", prayerTimes.isha, formatTime12(prayerTimes.isha), true, "isha")

        // Next day Fajr
        val calendar = Calendar.getInstance()
        calendar.time = now
        calendar.add(Calendar.DAY_OF_YEAR, 1)
        val tomorrowTimes = getPrayerTimesForDate(location, calendar.time)
        return PrayerInfo("الفجر", tomorrowTimes.fajr, formatTime12(tomorrowTimes.fajr), true, "fajr")
    }

    fun getRemainingTimeText(nextTime: Date, now: Date): String {
        val diffMs = nextTime.time - now.time
        if (diffMs <= 0) return "أقل من دقيقة"
        
        val totalSecs = diffMs / 1000
        val hours = totalSecs / 3600
        val minutes = (totalSecs % 3600) / 60
        
        return if (hours > 0 && minutes > 0) {
            "متبقي $hours س و $minutes د"
        } else if (hours > 0) {
            "متبقي $hours س"
        } else if (minutes > 0) {
            "متبقي $minutes د"
        } else {
            "متبقي أقل من دقيقة"
        }
    }

    fun getHijriDateText(): String {
        return try {
            val hijrahDate = HijrahDate.now()
            val formatter = DateTimeFormatter.ofPattern("d MMMM yyyy", Locale("ar"))
            formatter.format(hijrahDate) + " هـ"
        } catch (e: Exception) {
            ""
        }
    }

    fun getShortHijriDateText(): String {
        return try {
            val hijrahDate = HijrahDate.now()
            val formatter = DateTimeFormatter.ofPattern("d MMMM yyyy", Locale("ar"))
            formatter.format(hijrahDate)
        } catch (e: Exception) {
            ""
        }
    }

    fun getGregorianDateText(): String {
        val date = Date()
        val format = SimpleDateFormat("EEEE، d MMMM yyyy", Locale("ar"))
        return format.format(date)
    }

    fun getShortGregorianDateText(): String {
        val date = Date()
        val format = SimpleDateFormat("EEEE، d MMMM", Locale("ar"))
        return format.format(date)
    }
}
