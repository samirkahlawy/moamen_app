package com.samirkahlawy.moamenpro

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.MediaPlayer
import android.os.Build
import java.io.File
import java.util.Calendar

object CustomAzanScheduler {
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val NATIVE_PREFS = "moamen_custom_azan_prefs"

    private const val KEY_CUSTOM_AZAN_PATH = "flutter.settings_custom_azan_path"
    private const val KEY_SCHEDULED_CODES = "scheduled_custom_azan_codes"
    private const val REQUEST_CODE_BASE = 71000

    const val ACTION_PLAY_CUSTOM_AZAN = "com.samirkahlawy.moamenpro.ACTION_PLAY_CUSTOM_AZAN"
    const val EXTRA_PRAYER_NAME = "extra_prayer_name"
    const val EXTRA_PRAYER_KEY = "extra_prayer_key"

    fun getCustomAzanPath(context: Context): String? {
        val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val path = prefs.getString(KEY_CUSTOM_AZAN_PATH, null)?.trim()
        if (path.isNullOrEmpty()) return null
        val file = File(path)
        if (!file.exists() || file.length() <= 0L) return null
        return path
    }

    fun validateAudioFile(path: String): Boolean {
        val file = File(path)
        if (!file.exists() || file.length() <= 0L) return false
        var player: MediaPlayer? = null
        return try {
            player = MediaPlayer().apply {
                setDataSource(path)
                prepare()
            }
            true
        } catch (_: Exception) {
            false
        } finally {
            try {
                player?.release()
            } catch (_: Exception) {
            }
        }
    }

    fun scheduleIfCustomActive(context: Context): Boolean {
        if (getCustomAzanPath(context) == null) {
            cancelAll(context)
            return false
        }
        return scheduleUpcoming(context)
    }

    fun scheduleUpcoming(context: Context): Boolean {
        cancelAll(context)

        if (getCustomAzanPath(context) == null) {
            return false
        }

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
            return false
        }

        val calculator = PrayerTimesCalculator(context)
        val location = calculator.getStoredLocation() ?: return false
        val flutterPrefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)

        val nowMillis = System.currentTimeMillis()
        val scheduledCodes = mutableSetOf<String>()

        for (dayOffset in 0..6) {
            val calendar = Calendar.getInstance().apply {
                timeInMillis = nowMillis
                add(Calendar.DAY_OF_YEAR, dayOffset)
            }
            val dailyTimes = calculator.getPrayerTimesForDate(location, calendar.time)
            val prayers = listOf(
                Triple("fajr", "الفجر", dailyTimes.fajr.time),
                Triple("dhuhr", "الظهر", dailyTimes.dhuhr.time),
                Triple("asr", "العصر", dailyTimes.asr.time),
                Triple("maghrib", "المغرب", dailyTimes.maghrib.time),
                Triple("isha", "العشاء", dailyTimes.isha.time)
            )

            for ((index, prayer) in prayers.withIndex()) {
                val (key, nameAr, triggerMillis) = prayer
                val enabled = flutterPrefs.getBoolean("flutter.azan_alarm_$key", true)
                if (!enabled || triggerMillis <= nowMillis) continue

                val requestCode = REQUEST_CODE_BASE + (dayOffset * 10) + index
                val intent = Intent(context, CustomAzanReceiver::class.java).apply {
                    action = ACTION_PLAY_CUSTOM_AZAN
                    putExtra(EXTRA_PRAYER_KEY, key)
                    putExtra(EXTRA_PRAYER_NAME, nameAr)
                }
                val pendingIntent = PendingIntent.getBroadcast(
                    context,
                    requestCode,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )

                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        alarmManager.setExactAndAllowWhileIdle(
                            AlarmManager.RTC_WAKEUP,
                            triggerMillis,
                            pendingIntent
                        )
                    } else {
                        alarmManager.setExact(
                            AlarmManager.RTC_WAKEUP,
                            triggerMillis,
                            pendingIntent
                        )
                    }
                    scheduledCodes.add(requestCode.toString())
                } catch (_: SecurityException) {
                    return false
                }
            }
        }

        context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
            .edit()
            .putStringSet(KEY_SCHEDULED_CODES, scheduledCodes)
            .apply()

        return scheduledCodes.isNotEmpty()
    }

    fun cancelAll(context: Context) {
        val prefs = context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
        val codes = prefs.getStringSet(KEY_SCHEDULED_CODES, emptySet()) ?: emptySet()
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        for (codeStr in codes) {
            val code = codeStr.toIntOrNull() ?: continue
            val intent = Intent(context, CustomAzanReceiver::class.java).apply {
                action = ACTION_PLAY_CUSTOM_AZAN
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                code,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (pendingIntent != null) {
                alarmManager.cancel(pendingIntent)
                pendingIntent.cancel()
            }
        }

        prefs.edit().remove(KEY_SCHEDULED_CODES).apply()
    }
}
