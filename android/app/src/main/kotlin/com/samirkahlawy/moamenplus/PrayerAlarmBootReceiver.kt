package com.samirkahlawy.moamenpro

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class PrayerAlarmBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        PrayerAlarmScheduler.sync(context)
    }
}
