package com.samirkahlawy.moamenpro

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.samirkahlawy.moamenpro/widget").setMethodCallHandler { call, result ->
            if (call.method == "updateWidgets") {
                val context = applicationContext
                val widgetManager = AppWidgetManager.getInstance(context)
                
                val ids2x2 = widgetManager.getAppWidgetIds(ComponentName(context, PrayerWidget2x2::class.java))
                for (id in ids2x2) {
                    PrayerWidget2x2.updateAppWidget(context, widgetManager, id)
                }
                
                val ids4x2 = widgetManager.getAppWidgetIds(ComponentName(context, PrayerWidget4x2::class.java))
                for (id in ids4x2) {
                    PrayerWidget4x2.updateAppWidget(context, widgetManager, id)
                }
                
                result.success(true)
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.samirkahlawy.moamenpro/silent_mode").setMethodCallHandler { call, result ->
            val context = applicationContext
            when (call.method) {
                "hasDndPermission" -> result.success(PrayerSilentScheduler.hasDndPermission(context))
                "openDndSettings" -> {
                    PrayerSilentScheduler.openDndSettings(this)
                    result.success(true)
                }
                "syncSilentSchedule" -> result.success(PrayerSilentScheduler.scheduleOrCancel(context))
                "isSilentSessionActive" -> result.success(PrayerSilentScheduler.isSessionActive(context))
                else -> result.notImplemented()
            }
        }
    }
}
