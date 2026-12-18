package com.samirkahlawy.moamenpro

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import java.util.Calendar
import java.util.Date

class PrayerWidget4x2 : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        updateAppWidget(context, appWidgetManager, appWidgetId)
    }

    companion object {
        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val views = RemoteViews(context.packageName, R.layout.widget_prayer_4x2)
            var accentColor = Color.parseColor("#FFE08A")

            try {
                val calculator = PrayerTimesCalculator(context)
                val location = calculator.getStoredLocation()

                if (location == null) {
                    views.setViewVisibility(R.id.widget_content, View.GONE)
                    views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
                } else {
                    views.setViewVisibility(R.id.widget_content, View.VISIBLE)
                    views.setViewVisibility(R.id.widget_empty, View.GONE)

                    val now = Date()
                    val prayerTimes = calculator.getPrayerTimesForDate(location, now)
                    val nextPrayer = calculator.getNextPrayer(prayerTimes, now, location)
                    val nextPalette = GlassWidgetRenderer.paletteForPrayer(nextPrayer.key)
                    accentColor = nextPalette.accentColor

                    // Hero Next-Prayer Card
                    views.setTextViewText(R.id.hero_prayer_name, nextPrayer.name)
                    views.setTextViewText(R.id.hero_prayer_time, nextPrayer.formattedTime)
                    views.setTextColor(R.id.hero_prayer_time, nextPalette.accentColor)
                    views.setInt(R.id.hero_prayer_dot, "setColorFilter", nextPalette.accentColor)

                    val remainingMs = nextPrayer.time.time - System.currentTimeMillis()
                    val baseTime = SystemClock.elapsedRealtime() + remainingMs
                    views.setChronometer(
                        R.id.widget_countdown_chronometer,
                        baseTime,
                        "متبقي %s",
                        true
                    )

                    // Compact single-line Hijri & Gregorian dates
                    views.setTextViewText(R.id.widget_hijri_date, calculator.getShortHijriDateText())
                    views.setTextViewText(R.id.widget_gregorian_date, calculator.getShortGregorianDateText())

                    // 3x2 prayer matrix with past / upcoming / active visual states
                    val prayers = calculator.getPrayerList(prayerTimes, nextPrayer.key)
                    val pastNameColor = Color.parseColor("#8CFFFFFF")
                    val pastTimeColor = Color.parseColor("#B3FFFFFF")

                    prayers.forEach { prayer ->
                        val (layoutId, nameId, timeId) = when (prayer.key) {
                            "fajr" -> Triple(R.id.fajr_layout, R.id.fajr_name, R.id.fajr_time)
                            "sunrise" -> Triple(R.id.sunrise_layout, R.id.sunrise_name, R.id.sunrise_time)
                            "dhuhr" -> Triple(R.id.dhuhr_layout, R.id.dhuhr_name, R.id.dhuhr_time)
                            "asr" -> Triple(R.id.asr_layout, R.id.asr_name, R.id.asr_time)
                            "maghrib" -> Triple(R.id.maghrib_layout, R.id.maghrib_name, R.id.maghrib_time)
                            "isha" -> Triple(R.id.isha_layout, R.id.isha_name, R.id.isha_time)
                            else -> Triple(R.id.fajr_layout, R.id.fajr_name, R.id.fajr_time)
                        }

                        val prayerPalette = GlassWidgetRenderer.paletteForPrayer(prayer.key)
                        views.setTextViewText(nameId, prayer.name)
                        views.setTextViewText(timeId, prayer.formattedTime)

                        when {
                            prayer.isNext -> {
                                views.setInt(layoutId, "setBackgroundResource", prayerPalette.activeBgRes)
                                views.setTextColor(nameId, Color.WHITE)
                                views.setTextColor(timeId, Color.WHITE)
                            }
                            prayer.time.before(now) -> {
                                views.setInt(layoutId, "setBackgroundResource", R.drawable.widget_prayer_item_past_bg)
                                views.setTextColor(nameId, pastNameColor)
                                views.setTextColor(timeId, pastTimeColor)
                            }
                            else -> {
                                views.setInt(layoutId, "setBackgroundResource", R.drawable.widget_prayer_item_bg)
                                views.setTextColor(nameId, prayerPalette.nameTintColor)
                                views.setTextColor(timeId, Color.WHITE)
                            }
                        }
                    }

                    // Schedule next update at next prayer time or midnight (whichever comes first)
                    val midnight = Calendar.getInstance().apply {
                        add(Calendar.DAY_OF_YEAR, 1)
                        set(Calendar.HOUR_OF_DAY, 0)
                        set(Calendar.MINUTE, 0)
                        set(Calendar.SECOND, 0)
                        set(Calendar.MILLISECOND, 0)
                    }.time

                    val nextUpdateTime = if (nextPrayer.time.before(midnight)) nextPrayer.time else midnight
                    scheduleNextUpdate(context, appWidgetId, nextUpdateTime)
                }
            } catch (e: Exception) {
                android.util.Log.e("PrayerWidget4x2", "Error updating widget", e)
                views.setViewVisibility(R.id.widget_content, View.GONE)
                views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
            }

            // Render iOS-inspired frosted & blurred backdrop
            try {
                val (pxW, pxH) = GlassWidgetRenderer.resolveWidgetPixelSize(
                    context, appWidgetManager, appWidgetId, 320, 148
                )
                val backdrop = GlassWidgetRenderer.createGlassBackdropBitmap(
                    context, pxW, pxH, accentColor
                )
                views.setImageViewBitmap(R.id.widget_glass_layer, backdrop)
            } catch (e: Throwable) {
                android.util.Log.w("PrayerWidget4x2", "Glass backdrop fallback to XML", e)
            }

            // Click intent to open app
            val intent = Intent(context, MainActivity::class.java)
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(android.R.id.background, pendingIntent)
            views.setOnClickPendingIntent(R.id.widget_content, pendingIntent)
            views.setOnClickPendingIntent(R.id.widget_empty, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        private fun scheduleNextUpdate(context: Context, appWidgetId: Int, targetTime: Date) {
            val intent = Intent(context, PrayerWidget4x2::class.java).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, intArrayOf(appWidgetId))
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                appWidgetId,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val triggerAtMillis = targetTime.time + 1500L

            try {
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
                    if (alarmManager.canScheduleExactAlarms()) {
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
                } else {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        triggerAtMillis,
                        pendingIntent
                    )
                }
            } catch (e: Exception) {
                alarmManager.set(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent
                )
            }
        }
    }
}
