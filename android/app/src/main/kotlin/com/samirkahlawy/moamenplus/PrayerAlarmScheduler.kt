package com.samirkahlawy.moamenpro

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import java.util.Calendar

object PrayerAlarmScheduler {
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val NATIVE_PREFS = "moamen_prayer_alarm_prefs"
    private const val KEY_ALARMS = "flutter.fajr_alarms_v1"
    private const val KEY_CODES = "codes"
    private const val BASE_CODE = 83000
    const val ACTION_RING = "com.samirkahlawy.moamenpro.PRAYER_ALARM_RING"
    const val EXTRA_TONE = "tone"
    const val EXTRA_PATH = "path"
    const val EXTRA_TITLE = "title"

    fun sync(context: Context): Boolean {
        cancel(context)
        val raw = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            .getString(KEY_ALARMS, null) ?: return false
        val alarms = try { JSONArray(raw) } catch (_: Exception) { return false }
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !manager.canScheduleExactAlarms()) return false
        val location = PrayerTimesCalculator(context).getStoredLocation() ?: return false
        val calculator = PrayerTimesCalculator(context)
        val now = System.currentTimeMillis()
        val codes = mutableSetOf<String>()

        for (day in 0..6) {
            val calendar = Calendar.getInstance().apply { timeInMillis = now; add(Calendar.DAY_OF_YEAR, day) }
            val times = calculator.getPrayerTimesForDate(location, calendar.time)
            for (index in 0 until alarms.length()) {
                val alarm = alarms.optJSONObject(index) ?: continue
                if (!alarm.optBoolean("enabled", true)) continue
                val prayer = alarm.optString("prayerType", "fajr")
                val target = when (prayer) {
                    "dhuhr" -> times.dhuhr.time
                    "asr" -> times.asr.time
                    "maghrib" -> times.maghrib.time
                    "isha" -> times.isha.time
                    else -> times.fajr.time
                }
                val offset = alarm.optInt("minutesBefore", 20).coerceIn(0, 720)
                val trigger = target - offset * 60_000L
                if (trigger <= now) continue
                val code = BASE_CODE + day * 10 + index
                val title = "منبّه قبل " + when (prayer) {
                    "dhuhr" -> "الظهر"; "asr" -> "العصر"; "maghrib" -> "المغرب"; "isha" -> "العشاء"; else -> "الفجر"
                }
                val intent = Intent(context, PrayerAlarmReceiver::class.java).apply {
                    action = ACTION_RING
                    putExtra(EXTRA_TONE, alarm.optString("toneId", "system"))
                    putExtra(EXTRA_PATH, alarm.optString("customTonePath", ""))
                    putExtra(EXTRA_TITLE, title)
                }
                val pending = PendingIntent.getBroadcast(context, code, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, trigger, pending)
                    else manager.setExact(AlarmManager.RTC_WAKEUP, trigger, pending)
                    codes.add(code.toString())
                } catch (_: SecurityException) { return false }
            }
        }
        context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE).edit().putStringSet(KEY_CODES, codes).apply()
        return codes.isNotEmpty()
    }

    fun cancel(context: Context) {
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val prefs = context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
        for (codeValue in prefs.getStringSet(KEY_CODES, emptySet()) ?: emptySet()) {
            val code = codeValue.toIntOrNull() ?: continue
            val intent = Intent(context, PrayerAlarmReceiver::class.java).apply { action = ACTION_RING }
            val pending = PendingIntent.getBroadcast(context, code, intent, PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)
            if (pending != null) { manager.cancel(pending); pending.cancel() }
        }
        prefs.edit().remove(KEY_CODES).apply()
    }
}
