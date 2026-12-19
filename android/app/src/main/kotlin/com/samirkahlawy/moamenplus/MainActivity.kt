package com.samirkahlawy.moamenpro

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        const val EXTRA_PLAYER_COMMAND = "player_command"

        /** القناة اللي ويدجت المشغّل بيبعت عليها أوامره وهو حي. */
        @Volatile
        var playerChannel: MethodChannel? = null

        /** أمر وصل من الويدجت والتطبيق لسه مش جاهز — بيتقرا أول ما Dart يطلب. */
        @Volatile
        var pendingPlayerCommand: String? = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        intent?.getStringExtra(EXTRA_PLAYER_COMMAND)?.let { pendingPlayerCommand = it }

        val widgetChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.samirkahlawy.moamenpro/widget"
        )
        widgetChannel.setMethodCallHandler { call, result ->
            val context = applicationContext
            when (call.method) {
                "updateWidgets" -> {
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
                }
                // Flutter كتب حالة المشغّل في التفضيلات؛ ده بيطلب من الويدجت يرسم من جديد.
                "updatePlayerWidgets" -> {
                    QuranPlayerWidgetRenderer.refreshAll(context)
                    result.success(true)
                }
                // أمر جاي من الويدجت قبل ما التطبيق يفتح.
                "consumePlayerCommand" -> {
                    val command = pendingPlayerCommand
                    pendingPlayerCommand = null
                    result.success(command)
                }
                else -> result.notImplemented()
            }
        }
        playerChannel = widgetChannel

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
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        intent.getStringExtra(EXTRA_PLAYER_COMMAND)?.let {
            pendingPlayerCommand = it
            // لو Dart جاهز، ياخده فوراً.
            playerChannel?.invokeMethod("playerCommand", it)
            pendingPlayerCommand = null
        }
    }

    override fun onDestroy() {
        playerChannel = null
        super.onDestroy()
    }
}
