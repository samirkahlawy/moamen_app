package com.samirkahlawy.moamenpro

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class PrayerSilentReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            PrayerSilentScheduler.ACTION_START_SILENT -> {
                val endTimeMillis = intent.getLongExtra(
                    PrayerSilentScheduler.EXTRA_END_TIME_MILLIS,
                    0L
                )
                PrayerSilentScheduler.enterSilentMode(context, endTimeMillis)
            }
            PrayerSilentScheduler.ACTION_END_SILENT -> {
                val expectedEndMillis = intent.getLongExtra(
                    PrayerSilentScheduler.EXTRA_EXPECTED_END_MILLIS,
                    0L
                )
                PrayerSilentScheduler.restoreSilentModeIfNeeded(
                    context = context,
                    expectedEndMillis = expectedEndMillis,
                    force = false
                )
                PrayerSilentScheduler.scheduleOrCancel(context)
            }
        }
    }
}

