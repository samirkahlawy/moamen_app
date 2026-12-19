package com.samirkahlawy.moamenpro

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews

/**
 * رسم ويدجت مشغّل القرآن (2x2 و 4x2).
 *
 * الحالة بتتقرا من نفس ملف التفضيلات اللي Flutter بيكتب فيه
 * (FlutterSharedPreferences، وكل مفتاح بيبدأ بـ "flutter.")، فمفيش أي
 * قناة إضافية مطلوبة عشان الويدجت يعرف مين القارئ وإيه السورة.
 *
 * الشكل الزجاجي: خلفية بيتولّدها [GlassWidgetRenderer] من ألوان ورق الحائط
 * (تدرّجات + طبقة حليبية + نويز). ده تقليد للبلور مش بلور حقيقي —
 * RemoteViews مش بيقدر يبلور ورق الحائط.
 */
object QuranPlayerWidgetRenderer {

    /** نسبة الحليب في الزجاج: 0 = شفاف تماماً، 1 = معتم. */
    const val GLASS_BLUR_RATIO = 0.62f

    private const val PREFS_NAME = "FlutterSharedPreferences"
    private const val KEY_RECITER = "flutter.quran_widget_reciter"
    private const val KEY_SURAH = "flutter.quran_widget_surah"
    private const val KEY_PLAYING = "flutter.quran_widget_playing"

    const val ACTION_TOGGLE = "com.samirkahlawy.moamenpro.QURAN_WIDGET_TOGGLE"
    const val ACTION_NEXT = "com.samirkahlawy.moamenpro.QURAN_WIDGET_NEXT"
    const val ACTION_PREV = "com.samirkahlawy.moamenpro.QURAN_WIDGET_PREV"

    private const val ACCENT = 0xFF14897A.toInt()

    data class PlayerState(
        val reciter: String,
        val surah: String,
        val playing: Boolean
    ) {
        val hasTrack: Boolean get() = reciter.isNotBlank() || surah.isNotBlank()
    }

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun readState(context: Context): PlayerState {
        val p = prefs(context)
        return PlayerState(
            reciter = p.getString(KEY_RECITER, "").orEmpty(),
            surah = p.getString(KEY_SURAH, "").orEmpty(),
            playing = p.getBoolean(KEY_PLAYING, false)
        )
    }

    fun render(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        layoutRes: Int,
        defaultWidthDp: Int,
        defaultHeightDp: Int
    ) {
        val views = RemoteViews(context.packageName, layoutRes)
        val state = readState(context)

        if (!state.hasTrack) {
            views.setViewVisibility(R.id.player_content, View.GONE)
            views.setViewVisibility(R.id.player_empty, View.VISIBLE)
        } else {
            views.setViewVisibility(R.id.player_content, View.VISIBLE)
            views.setViewVisibility(R.id.player_empty, View.GONE)

            views.setTextViewText(
                R.id.player_reciter,
                state.reciter.ifBlank { "مشغّل القرآن" }
            )
            views.setTextViewText(
                R.id.player_surah,
                state.surah.ifBlank { "اختر سورة من التطبيق" }
            )
            views.setTextViewText(
                R.id.player_status,
                if (state.playing) "قيد التشغيل" else "متوقف"
            )
            views.setInt(
                R.id.player_status,
                "setTextColor",
                if (state.playing) ACCENT else Color.parseColor("#94A3B8")
            )
            views.setImageViewResource(
                R.id.player_play,
                if (state.playing) R.drawable.ic_player_pause else R.drawable.ic_player_play
            )
            views.setInt(R.id.player_accent_bar, "setBackgroundColor", ACCENT)
        }

        // خلفية الزجاج: نفس رندرر ويدجت الصلاة، بنفس نسبة الحليب.
        try {
            val (pxW, pxH) = GlassWidgetRenderer.resolveWidgetPixelSize(
                context, appWidgetManager, appWidgetId, defaultWidthDp, defaultHeightDp
            )
            views.setImageViewBitmap(
                R.id.player_glass_layer,
                GlassWidgetRenderer.createLiquidGlassBitmap(
                    context, pxW, pxH, ACCENT, GLASS_BLUR_RATIO
                )
            )
        } catch (e: Throwable) {
            // لو فشل الرسم، الـ XML عنده خلفية زجاجية بديلة.
            android.util.Log.w("QuranWidget", "glass backdrop fallback", e)
        }

        // الضغط على جسم الويدجت بيفتح التطبيق.
        val openIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPending = PendingIntent.getActivity(
            context,
            appWidgetId,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.player_glass_layer, openPending)
        views.setOnClickPendingIntent(R.id.player_empty, openPending)
        views.setOnClickPendingIntent(R.id.player_surah, openPending)
        views.setOnClickPendingIntent(R.id.player_reciter, openPending)

        views.setOnClickPendingIntent(R.id.player_play, broadcast(context, ACTION_TOGGLE, 1))
        views.setOnClickPendingIntent(R.id.player_next, broadcast(context, ACTION_NEXT, 2))
        views.setOnClickPendingIntent(R.id.player_prev, broadcast(context, ACTION_PREV, 3))

        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    private fun broadcast(context: Context, action: String, requestCode: Int): PendingIntent {
        val intent = Intent(context, QuranPlayerActionReceiver::class.java).apply {
            this.action = action
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    /** بيحدّث كل نسخ الويدجت على الشاشة (2x2 و 4x2). */
    fun refreshAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context) ?: return

        val small = manager.getAppWidgetIds(
            ComponentName(context, QuranPlayerWidget2x2::class.java)
        )
        for (id in small) {
            QuranPlayerWidget2x2.updateAppWidget(context, manager, id)
        }

        val wide = manager.getAppWidgetIds(
            ComponentName(context, QuranPlayerWidget4x2::class.java)
        )
        for (id in wide) {
            QuranPlayerWidget4x2.updateAppWidget(context, manager, id)
        }
    }
}
