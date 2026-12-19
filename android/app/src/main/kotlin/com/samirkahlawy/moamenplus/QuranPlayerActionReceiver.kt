package com.samirkahlawy.moamenpro

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper

/**
 * أزرار الويدجت (تشغيل/إيقاف، التالي، السابق).
 *
 * القيد الحقيقي: ويدجت الشاشة الرئيسية مش بيدير جلسة صوت. لو التطبيق حي،
 * الأمر بيوصل للـ Flutter فوراً عن طريق القناة؛ ولو التطبيق مش شغال،
 * بنفتحه ومعاه الأمر عشان يكمّل التشغيل.
 */
class QuranPlayerActionReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val command = when (intent.action) {
            QuranPlayerWidgetRenderer.ACTION_TOGGLE -> "toggle"
            QuranPlayerWidgetRenderer.ACTION_NEXT -> "next"
            QuranPlayerWidgetRenderer.ACTION_PREV -> "previous"
            else -> return
        }

        val channel = MainActivity.playerChannel
        if (channel != null) {
            // استدعاء القناة لازم يكون على الـ main thread.
            Handler(Looper.getMainLooper()).post {
                try {
                    channel.invokeMethod("playerCommand", command)
                } catch (e: Throwable) {
                    android.util.Log.w("QuranWidget", "command delivery failed", e)
                }
            }
            return
        }

        // التطبيق مش شغال: بنفتحه ومعاه الأمر.
        val launch = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(MainActivity.EXTRA_PLAYER_COMMAND, command)
        }
        try {
            context.startActivity(launch)
        } catch (e: Throwable) {
            android.util.Log.w("QuranWidget", "could not launch app for command", e)
        }
    }
}
