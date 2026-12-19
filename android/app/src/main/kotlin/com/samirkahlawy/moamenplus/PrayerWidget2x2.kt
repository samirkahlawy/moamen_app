package com.samirkahlawy.moamenpro

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import java.util.Calendar
import java.util.Date

class PrayerWidget2x2 : AppWidgetProvider() {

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
            val views = RemoteViews(context.packageName, R.layout.widget_prayer_2x2)
            var accentColor = Color.parseColor("#E11D48")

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
                    val palette = GlassWidgetRenderer.paletteForPrayer(nextPrayer.key)
                    accentColor = palette.accentColor

                    views.setTextViewText(R.id.prayer_name, nextPrayer.name)
                    views.setTextViewText(R.id.prayer_time, nextPrayer.formattedTime)
                    views.setTextColor(R.id.prayer_time, palette.accentColor)
                    views.setInt(R.id.prayer_dot, "setColorFilter", palette.accentColor)

                    // Setup real-time countdown using Chronometer
                    val remainingMs = nextPrayer.time.time - System.currentTimeMillis()
                    val baseTime = android.os.SystemClock.elapsedRealtime() + remainingMs
                    views.setChronometer(
                        R.id.prayer_remaining_chronometer,
                        baseTime,
                        "متبقي %s",
                        true
                    )

                    // Calculate next update time (either next prayer time or midnight to refresh calendar date)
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
                android.util.Log.e("PrayerWidget2x2", "Error updating widget", e)
                views.setViewVisibility(R.id.widget_content, View.GONE)
                views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
            }

            // Render adaptive frosted-glass backdrop reflecting the home screen wallpaper
            try {
                val (pxW, pxH) = GlassWidgetRenderer.resolveWidgetPixelSize(
                    context, appWidgetManager, appWidgetId, 176, 176
                )
                val backdrop = GlassWidgetRenderer.createLiquidGlassBitmap(
                    context, pxW, pxH, accentColor,
                    GlassWidgetRenderer.DEFAULT_GLASS_BLUR_RATIO
                )
                views.setImageViewBitmap(R.id.widget_glass_layer, backdrop)
            } catch (e: Throwable) {
                android.util.Log.w("PrayerWidget2x2", "Glass backdrop fallback to XML", e)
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
            val intent = Intent(context, PrayerWidget2x2::class.java).apply {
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

