package com.samirkahlawy.moamenpro

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.samirkahlawy.moamenpro/prayer_countdown"
        ).setMethodCallHandler { call, result ->
            val context = applicationContext
            when (call.method) {
                "sync" -> result.success(PrayerCountdownNotificationScheduler.scheduleOrCancel(context))
                "cancel" -> {
                    PrayerCountdownNotificationScheduler.cancel(context)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.samirkahlawy.moamenpro/fajr_alarm"
        ).setMethodCallHandler { call, result ->
            val context = applicationContext
            when (call.method) {
                "sync" -> result.success(PrayerAlarmScheduler.sync(context))
                "cancel" -> {
                    PrayerAlarmScheduler.cancel(context)
                    result.success(true)
                }
                "previewTone" -> {
                    val tone = call.argument<String>("toneId") ?: "system"
                    val path = call.argument<String>("path")
                    result.success(AlarmTonePreview.play(context, tone, path))
                }
                "stopTonePreview" -> {
                    AlarmTonePreview.stop()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.samirkahlawy.moamenpro/widget"
        ).setMethodCallHandler { call, result ->
            if (call.method == "updateWidgets") {
                val context = applicationContext
                val widgetManager = AppWidgetManager.getInstance(context)

                val ids2x2 = widgetManager.getAppWidgetIds(
                    ComponentName(context, PrayerWidget2x2::class.java)
                )
                for (id in ids2x2) {
                    PrayerWidget2x2.updateAppWidget(context, widgetManager, id)
                }

                val ids4x2 = widgetManager.getAppWidgetIds(
                    ComponentName(context, PrayerWidget4x2::class.java)
                )
                for (id in ids4x2) {
                    PrayerWidget4x2.updateAppWidget(context, widgetManager, id)
                }

                result.success(true)
            } else {
                result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.samirkahlawy.moamenpro/silent_mode"
        ).setMethodCallHandler { call, result ->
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

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.samirkahlawy.moamenpro/app_icon"
        ).setMethodCallHandler { call, result ->
            if (call.method != "setIcon") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val iconId = call.argument<String>("id")
            val validIds = (1..10).map { "icon_$it" }
            if (iconId !in validIds) {
                result.success(false)
                return@setMethodCallHandler
            }

            val manager = applicationContext.packageManager
            // MainActivity is the default launcher entry so Flutter can discover it.
            // When a custom icon is selected, disable that entry and enable exactly one alias.
            val mainActivity = ComponentName(applicationContext, MainActivity::class.java)
            manager.setComponentEnabledSetting(
                mainActivity,
                if (iconId == "icon_1") PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                PackageManager.DONT_KILL_APP
            )

            validIds.forEach { id ->
                val component = ComponentName(
                    applicationContext,
                    "${applicationContext.packageName}.MainActivityIcon_${id.substringAfter("icon_")}"
                )
                manager.setComponentEnabledSetting(
                    component,
                    if (id == iconId && id != "icon_1") PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                    else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                    PackageManager.DONT_KILL_APP
                )
            }
            result.success(true)
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.samirkahlawy.moamenpro/azan_sound"
        ).setMethodCallHandler { call, result ->
            val context = applicationContext
            when (call.method) {
                "validateAudioFile" -> {
                    val path = call.argument<String>("path")
                    result.success(path?.let { CustomAzanScheduler.validateAudioFile(it) } ?: false)
                }
                "syncCustomAzanSchedule" ->
                    result.success(CustomAzanScheduler.scheduleIfCustomActive(context))
                "cancelCustomAzanSchedule" -> {
                    CustomAzanScheduler.cancelAll(context)
                    result.success(true)
                }
                "stopCustomAzanPlayback" -> {
                    val intent = android.content.Intent(context, CustomAzanService::class.java).apply {
                        action = CustomAzanService.ACTION_STOP_AZAN
                    }
                    context.startService(intent)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}

