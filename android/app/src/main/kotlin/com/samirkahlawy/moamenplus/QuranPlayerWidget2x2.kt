package com.samirkahlawy.moamenpro

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.Bundle

/** ويدجت مشغّل القرآن 2x2. */
class QuranPlayerWidget2x2 : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, id)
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
        const val LAYOUT = R.layout.widget_player_2x2
        const val DEFAULT_WIDTH_DP = 176
        const val DEFAULT_HEIGHT_DP = 176

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            QuranPlayerWidgetRenderer.render(
                context,
                appWidgetManager,
                appWidgetId,
                LAYOUT,
                DEFAULT_WIDTH_DP,
                DEFAULT_HEIGHT_DP
            )
        }
    }
}
