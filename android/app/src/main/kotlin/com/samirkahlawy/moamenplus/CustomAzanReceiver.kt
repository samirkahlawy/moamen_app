package com.samirkahlawy.moamenpro

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build

class CustomAzanReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != CustomAzanScheduler.ACTION_PLAY_CUSTOM_AZAN) return

        val prayerName = intent.getStringExtra(CustomAzanScheduler.EXTRA_PRAYER_NAME) ?: "الصلاة"
        val prayerKey = intent.getStringExtra(CustomAzanScheduler.EXTRA_PRAYER_KEY) ?: "prayer"

        val serviceIntent = Intent(context, CustomAzanService::class.java).apply {
            action = CustomAzanService.ACTION_START_AZAN
            putExtra(CustomAzanScheduler.EXTRA_PRAYER_NAME, prayerName)
            putExtra(CustomAzanScheduler.EXTRA_PRAYER_KEY, prayerKey)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent)
        } else {
            context.startService(serviceIntent)
        }
    }
}
