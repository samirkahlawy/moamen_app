package com.samirkahlawy.moamenpro

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import android.provider.Settings
import java.util.Calendar

object PrayerSilentScheduler {
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val NATIVE_PREFS = "moamen_silent_mode_prefs"

    private const val KEY_ENABLED = "flutter.settings_azan_silent_enabled"
    private const val KEY_DURATION_MINUTES = "flutter.settings_azan_silent_duration_minutes"

    private const val KEY_IS_ACTIVE = "is_silent_session_active"
    private const val KEY_SAVED_RINGER_MODE = "saved_ringer_mode"
    private const val KEY_SAVED_INTERRUPTION_FILTER = "saved_interruption_filter"
    private const val KEY_ACTIVE_END_MILLIS = "active_session_end_millis"
    private const val KEY_SCHEDULED_CODES = "scheduled_request_codes"

    const val ACTION_START_SILENT = "com.samirkahlawy.moamenpro.ACTION_START_SILENT"
    const val ACTION_END_SILENT = "com.samirkahlawy.moamenpro.ACTION_END_SILENT"
    const val EXTRA_END_TIME_MILLIS = "extra_end_time_millis"
    const val EXTRA_EXPECTED_END_MILLIS = "extra_expected_end_millis"

    private const val DEFAULT_DURATION_MINUTES = 30
    private const val START_REQUEST_BASE = 61000
    private const val END_REQUEST_BASE = 62000

    fun hasDndPermission(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val notificationManager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return notificationManager.isNotificationPolicyAccessGranted
    }

    fun openDndSettings(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
    }

    fun isFeatureEnabled(context: Context): Boolean {
        val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        return prefs.getBoolean(KEY_ENABLED, false)
    }

    /**
     * من أندرويد 15 (API 35) ولو targetSdk 35+، التطبيق مش بيقدر يغيّر حالة
     * عدم الإزعاج العامة: كل استدعاء لـ setInterruptionFilter بيعمل أو يحدّث
     * AutomaticZenRule ضمنية خاصة بالتطبيق، والنظام بيجمع القواعد ويطبّق
     * الأكثر تقييداً.
     *
     * يعني مفيش «فلتر قديم» نحفظه ونرجّعه — currentInterruptionFilter بيرجّع
     * ناتج تجميع قواعد كل التطبيقات والمستخدم، مش قاعدتنا. بنطفي قاعدتنا
     * بـ INTERRUPTION_FILTER_ALL وبس، والباقي بيفضل زي ما هو.
     */
    private fun usesImplicitZenRule(context: Context): Boolean =
        Build.VERSION.SDK_INT >= 35 && context.applicationInfo.targetSdkVersion >= 35

    fun getDurationMinutes(context: Context): Int {
        val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val raw = prefs.all[KEY_DURATION_MINUTES]
        val minutes = when (raw) {
            is Number -> raw.toInt()
            is String -> raw.toIntOrNull() ?: DEFAULT_DURATION_MINUTES
            else -> DEFAULT_DURATION_MINUTES
        }
        return minutes.coerceIn(5, 180)
    }

    fun isSessionActive(context: Context): Boolean {
        val prefs = context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
        return prefs.getBoolean(KEY_IS_ACTIVE, false)
    }

    fun scheduleOrCancel(context: Context): Boolean {
        cancelAllAlarms(context)

        if (!isFeatureEnabled(context)) {
            restoreSilentModeIfNeeded(context, expectedEndMillis = 0L, force = true)
            return false
        }

        if (!hasDndPermission(context)) {
            return false
        }

        val calculator = PrayerTimesCalculator(context)
        val location = calculator.getStoredLocation() ?: return false

        val durationMinutes = getDurationMinutes(context)
        val durationMillis = durationMinutes * 60_000L
        val nowMillis = System.currentTimeMillis()
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        val scheduledCodes = mutableSetOf<String>()
        var currentlyInSilentWindow = false
        var activeEndMillis = 0L

        for (dayOffset in 0..2) {
            val calendar = Calendar.getInstance().apply {
                timeInMillis = nowMillis
                add(Calendar.DAY_OF_YEAR, dayOffset)
            }
            val dailyTimes = calculator.getPrayerTimesForDate(location, calendar.time)
            val adhanTimes = listOf(
                dailyTimes.fajr.time,
                dailyTimes.dhuhr.time,
                dailyTimes.asr.time,
                dailyTimes.maghrib.time,
                dailyTimes.isha.time
            )

            adhanTimes.forEachIndexed { prayerIndex, startMillis ->
                val endMillis = startMillis + durationMillis
                val slotIndex = (dayOffset * 10) + prayerIndex

                if (nowMillis in startMillis until endMillis) {
                    currentlyInSilentWindow = true
                    if (endMillis > activeEndMillis) {
                        activeEndMillis = endMillis
                    }
                    val endCode = END_REQUEST_BASE + slotIndex
                    scheduleAlarm(
                        context = context,
                        alarmManager = alarmManager,
                        requestCode = endCode,
                        action = ACTION_END_SILENT,
                        triggerAtMillis = endMillis,
                        extraKey = EXTRA_EXPECTED_END_MILLIS,
                        extraValue = endMillis
                    )
                    scheduledCodes.add(endCode.toString())
                } else if (startMillis > nowMillis) {
                    val startCode = START_REQUEST_BASE + slotIndex
                    val endCode = END_REQUEST_BASE + slotIndex

                    scheduleAlarm(
                        context = context,
                        alarmManager = alarmManager,
                        requestCode = startCode,
                        action = ACTION_START_SILENT,
                        triggerAtMillis = startMillis,
                        extraKey = EXTRA_END_TIME_MILLIS,
                        extraValue = endMillis
                    )
                    scheduleAlarm(
                        context = context,
                        alarmManager = alarmManager,
                        requestCode = endCode,
                        action = ACTION_END_SILENT,
                        triggerAtMillis = endMillis,
                        extraKey = EXTRA_EXPECTED_END_MILLIS,
                        extraValue = endMillis
                    )
                    scheduledCodes.add(startCode.toString())
                    scheduledCodes.add(endCode.toString())
                }
            }
        }

        val nativePrefs = context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
        nativePrefs.edit().putStringSet(KEY_SCHEDULED_CODES, scheduledCodes).apply()

        if (currentlyInSilentWindow && activeEndMillis > nowMillis) {
            enterSilentMode(context, activeEndMillis)
        } else if (isSessionActive(context)) {
            restoreSilentModeIfNeeded(context, expectedEndMillis = 0L, force = true)
        }

        return true
    }

    fun enterSilentMode(context: Context, endTimeMillis: Long) {
        if (!isFeatureEnabled(context) || !hasDndPermission(context)) return

        val notificationManager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val nativePrefs = context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
        val alreadyActive = nativePrefs.getBoolean(KEY_IS_ACTIVE, false)

        val editor = nativePrefs.edit()
        // على أندرويد 15+ (targetSdk 35+) مفيش معنى لحفظ الفلتر العام:
        // مش هو اللي بنغيّره، والقيمة اللي بنقراها ناتج تجميع كل القواعد.
        if (!alreadyActive && !usesImplicitZenRule(context)) {
            editor.putInt(
                KEY_SAVED_INTERRUPTION_FILTER,
                notificationManager.currentInterruptionFilter
            )
        }
        editor.putBoolean(KEY_IS_ACTIVE, true)
        editor.putLong(KEY_ACTIVE_END_MILLIS, endTimeMillis)
        editor.apply()

        // وضع "المنبهات فقط" بدل تحويل الجرس لوضع صامت:
        // المكالمات والإشعارات بتتقفل، لكن المنبهات (وقناة الأذان المتسجلة كـ alarm)
        // بتعدّي. تحويل ringerMode لصامت هو اللي كان بيكتم صوت الأذان نفسه.
        try {
            if (notificationManager.currentInterruptionFilter !=
                NotificationManager.INTERRUPTION_FILTER_ALARMS
            ) {
                notificationManager.setInterruptionFilter(
                    NotificationManager.INTERRUPTION_FILTER_ALARMS
                )
            }
        } catch (_: SecurityException) {
            // Permission may have been revoked by user in system settings.
        }
    }

    fun restoreSilentModeIfNeeded(
        context: Context,
        expectedEndMillis: Long,
        force: Boolean = false
    ) {
        val nativePrefs = context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
        val isActive = nativePrefs.getBoolean(KEY_IS_ACTIVE, false)
        if (!isActive) return

        val activeEndMillis = nativePrefs.getLong(KEY_ACTIVE_END_MILLIS, 0L)
        if (!force && expectedEndMillis > 0L && activeEndMillis > expectedEndMillis + 5_000L) {
            return
        }

        val savedFilter = nativePrefs.getInt(
            KEY_SAVED_INTERRUPTION_FILTER,
            NotificationManager.INTERRUPTION_FILTER_ALL
        )
        // ترحيل: نسخة قديمة كانت بتحوّل الجرس لصامت وتسيب المفتاح ده.
        val hadSavedRingerMode = nativePrefs.contains(KEY_SAVED_RINGER_MODE)
        val savedRingerMode =
            nativePrefs.getInt(KEY_SAVED_RINGER_MODE, AudioManager.RINGER_MODE_NORMAL)

        nativePrefs.edit()
            .putBoolean(KEY_IS_ACTIVE, false)
            .putLong(KEY_ACTIVE_END_MILLIS, 0L)
            .remove(KEY_SAVED_INTERRUPTION_FILTER)
            .remove(KEY_SAVED_RINGER_MODE)
            .apply()

        if (!hasDndPermission(context)) return

        val notificationManager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        try {
            if (usesImplicitZenRule(context)) {
                // بنطفي قاعدتنا الضمنية. الفلتر العام مش بتاعنا ومش بنلمسه:
                // setInterruptionFilter(ALL) بيطفي القاعدة بتاعتنا وبس.
                notificationManager.setInterruptionFilter(
                    NotificationManager.INTERRUPTION_FILTER_ALL
                )
            } else if (notificationManager.currentInterruptionFilter ==
                NotificationManager.INTERRUPTION_FILTER_ALARMS
            ) {
                // قبل أندرويد 15 الاستدعاء بيغيّر الحالة العامة فعلاً،
                // فبنرجّع اللي كان متسجل.
                notificationManager.setInterruptionFilter(savedFilter)
            }
        } catch (_: SecurityException) {
            // Ignore if system policy access was revoked.
        }

        if (!hadSavedRingerMode) return
        val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        try {
            if (audioManager.ringerMode == AudioManager.RINGER_MODE_SILENT &&
                savedRingerMode != AudioManager.RINGER_MODE_SILENT
            ) {
                audioManager.ringerMode = savedRingerMode
            }
        } catch (_: SecurityException) {
            // Ignore if system policy access was revoked.
        }
    }

    private fun scheduleAlarm(
        context: Context,
        alarmManager: AlarmManager,
        requestCode: Int,
        action: String,
        triggerAtMillis: Long,
        extraKey: String,
        extraValue: Long
    ) {
        val intent = Intent(context, PrayerSilentReceiver::class.java).apply {
            this.action = action
            putExtra(extraKey, extraValue)
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val pendingIntent = PendingIntent.getBroadcast(context, requestCode, intent, flags)

        val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            alarmManager.canScheduleExactAlarms()
        } else {
            true
        }

        try {
            if (canExact) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent
                )
            } else {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent
                )
            }
        } catch (_: SecurityException) {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerAtMillis,
                pendingIntent
            )
        }
    }

    private fun cancelAllAlarms(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val nativePrefs = context.getSharedPreferences(NATIVE_PREFS, Context.MODE_PRIVATE)
        val storedCodes = nativePrefs.getStringSet(KEY_SCHEDULED_CODES, emptySet()) ?: emptySet()

        val flags = PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        for (codeStr in storedCodes) {
            val code = codeStr.toIntOrNull() ?: continue
            val action = if (code >= END_REQUEST_BASE) ACTION_END_SILENT else ACTION_START_SILENT
            val intent = Intent(context, PrayerSilentReceiver::class.java).apply {
                this.action = action
            }
            val pendingIntent = PendingIntent.getBroadcast(context, code, intent, flags)
            if (pendingIntent != null) {
                alarmManager.cancel(pendingIntent)
                pendingIntent.cancel()
            }
        }

        nativePrefs.edit().remove(KEY_SCHEDULED_CODES).apply()
    }
}

