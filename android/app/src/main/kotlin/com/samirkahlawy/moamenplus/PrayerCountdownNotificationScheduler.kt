package com.samirkahlawy.moamenpro

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews
import java.util.Calendar
import java.util.Date
import java.util.Locale

object PrayerCountdownNotificationScheduler {
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val ENABLED_KEY =
        "flutter.settings_prayer_countdown_notification_enabled"

    const val ACTION_REFRESH =
        "com.samirkahlawy.moamenpro.ACTION_REFRESH_PRAYER_COUNTDOWN"

    private const val CHANNEL_ID = "prayer_countdown_silent_v1"
    private const val CHANNEL_NAME = "إشعار الصلاة القادمة"
    private const val NOTIFICATION_ID = 73001
    private const val ALARM_REQUEST_CODE = 73002

    private data class NextAdhanPrayer(
        val name: String,
        val time: Date
    )

    fun scheduleOrCancel(context: Context): Boolean {
        cancelScheduledUpdate(context)

        if (!isEnabled(context)) {
            cancelNotification(context)
            return false
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
        ) {
            return false
        }

        val calculator = PrayerTimesCalculator(context)
        val location = calculator.getStoredLocation() ?: run {
            cancelNotification(context)
            return false
        }

        val now = Date()
        val nextPrayer = findNextAdhanPrayer(calculator, location, now)
        val posted = showNotification(context, nextPrayer)
        if (!posted) return false

        scheduleRefresh(context, nextPrayer.time.time + 1_500L)
        return true
    }

    fun cancel(context: Context) {
        cancelScheduledUpdate(context)
        cancelNotification(context)
    }

    private fun isEnabled(context: Context): Boolean {
        return context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            .getBoolean(ENABLED_KEY, false)
    }

    private fun findNextAdhanPrayer(
        calculator: PrayerTimesCalculator,
        location: PrayerTimesCalculator.StoredLocation,
        now: Date
    ): NextAdhanPrayer {
        val today = calculator.getPrayerTimesForDate(location, now)
        val todayPrayers = listOf(
            "الفجر" to today.fajr,
            "الظهر" to today.dhuhr,
            "العصر" to today.asr,
            "المغرب" to today.maghrib,
            "العشاء" to today.isha
        )

        val nextToday = todayPrayers.firstOrNull { (_, time) -> time.after(now) }
        if (nextToday != null) {
            return NextAdhanPrayer(nextToday.first, nextToday.second)
        }

        val tomorrow = Calendar.getInstance().apply {
            time = now
            add(Calendar.DAY_OF_YEAR, 1)
        }
        val tomorrowTimes = calculator.getPrayerTimesForDate(location, tomorrow.time)
        return NextAdhanPrayer("الفجر", tomorrowTimes.fajr)
    }

    private fun showNotification(
        context: Context,
        nextPrayer: NextAdhanPrayer
    ): Boolean {
        val notificationManager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
            !notificationManager.areNotificationsEnabled()
        ) {
            return false
        }
        createNotificationChannel(notificationManager)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            notificationManager.getNotificationChannel(CHANNEL_ID)?.importance ==
                NotificationManager.IMPORTANCE_NONE
        ) {
            return false
        }

        val isNightMode =
            (context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
                Configuration.UI_MODE_NIGHT_YES
        val primaryTextColor = if (isNightMode) Color.WHITE else Color.rgb(32, 33, 36)
        val accentTextColor = if (isNightMode) Color.rgb(119, 218, 181) else Color.rgb(14, 124, 123)

        val appIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentIntent = PendingIntent.getActivity(
            context,
            NOTIFICATION_ID,
            appIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val prayerTime = formatTime(nextPrayer.time)
        val remoteViews = RemoteViews(
            context.packageName,
            R.layout.notification_prayer_countdown
        ).apply {
            setTextViewText(R.id.notification_prayer_label, "الصلاة القادمة")
            setTextColor(R.id.notification_prayer_label, accentTextColor)
            setTextViewText(
                R.id.notification_prayer_name,
                "${nextPrayer.name} — الساعة $prayerTime"
            )
            setTextColor(R.id.notification_prayer_name, primaryTextColor)
            setTextColor(R.id.notification_prayer_countdown, accentTextColor)

            val remainingMillis =
                (nextPrayer.time.time - System.currentTimeMillis()).coerceAtLeast(0L)
            val chronometerBase = SystemClock.elapsedRealtime() + remainingMillis
            setChronometer(
                R.id.notification_prayer_countdown,
                chronometerBase,
                "متبقي على الصلاة: %s",
                true
            )
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                setChronometerCountDown(R.id.notification_prayer_countdown, true)
            }
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, CHANNEL_ID)
        } else {
            Notification.Builder(context)
        }

        builder
            .setSmallIcon(R.drawable.ic_notification_prayer)
            .setContentTitle("الصلاة القادمة")
            .setContentText("${nextPrayer.name} — الساعة $prayerTime")
            .setContentIntent(contentIntent)
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(true)
            .setCategory(Notification.CATEGORY_STATUS)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setShowWhen(false)
            .setSound(null)
            .setVibrate(null)
            .setPriority(Notification.PRIORITY_LOW)
            .setColor(0xFF0E7C7B.toInt())

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            builder
                .setCustomContentView(remoteViews)
                .setCustomBigContentView(remoteViews)
                .setStyle(Notification.DecoratedCustomViewStyle())
        }

        return try {
            notificationManager.notify(NOTIFICATION_ID, builder.build())
            true
        } catch (_: SecurityException) {
            false
        }
    }

    private fun createNotificationChannel(manager: NotificationManager) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return

        val channel = NotificationChannel(
            CHANNEL_ID,
            CHANNEL_NAME,
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            description = "يعرض الصلاة التالية وموعدها والوقت المتبقي"
            setSound(null, null)
            enableVibration(false)
            enableLights(false)
            setShowBadge(false)
            lockscreenVisibility = Notification.VISIBILITY_PRIVATE
        }
        manager.createNotificationChannel(channel)
    }

    private fun scheduleRefresh(context: Context, triggerAtMillis: Long) {
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pendingIntent = refreshPendingIntent(context)
        val trigger = triggerAtMillis.coerceAtLeast(System.currentTimeMillis() + 1_000L)

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                !alarmManager.canScheduleExactAlarms()
            ) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    trigger,
                    pendingIntent
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    trigger,
                    pendingIntent
                )
            } else {
                alarmManager.setExact(
                    AlarmManager.RTC_WAKEUP,
                    trigger,
                    pendingIntent
                )
            }
        } catch (_: SecurityException) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        trigger,
                        pendingIntent
                    )
                } else {
                    alarmManager.set(
                        AlarmManager.RTC_WAKEUP,
                        trigger,
                        pendingIntent
                    )
                }
            } catch (_: Exception) {
                // The visible countdown remains valid; next app launch will resync it.
            }
        }
    }

    private fun cancelScheduledUpdate(context: Context) {
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmManager.cancel(refreshPendingIntent(context))
    }

    private fun refreshPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, PrayerCountdownNotificationReceiver::class.java)
            .setAction(ACTION_REFRESH)
        return PendingIntent.getBroadcast(
            context,
            ALARM_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun cancelNotification(context: Context) {
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.cancel(NOTIFICATION_ID)
    }

    private fun formatTime(date: Date): String {
        val calendar = Calendar.getInstance().apply { time = date }
        val hour24 = calendar.get(Calendar.HOUR_OF_DAY)
        val hour12 = if (hour24 % 12 == 0) 12 else hour24 % 12
        val minute = calendar.get(Calendar.MINUTE)
        val period = if (hour24 < 12) "ص" else "م"
        return String.format(Locale.US, "%02d:%02d %s", hour12, minute, period)
    }
}

class PrayerCountdownNotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == PrayerCountdownNotificationScheduler.ACTION_REFRESH) {
            PrayerCountdownNotificationScheduler.scheduleOrCancel(context)
        }
    }
}

class PrayerCountdownNotificationBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED -> {
                PrayerCountdownNotificationScheduler.scheduleOrCancel(context)
            }
        }
    }
}
