package com.samirkahlawy.moamenpro

import android.app.WallpaperColors
import android.app.WallpaperManager
import android.appwidget.AppWidgetManager
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.Shader
import android.os.Build
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Renders an adaptive frosted-glass backdrop bitmap that reflects the user's
 * current home-screen wallpaper colors and brightness, paired with realistic
 * sky-inspired color palettes for each prayer time.
 */
object GlassWidgetRenderer {

    data class PrayerPalette(
        val accentColor: Int,
        val nameTintColor: Int,
        val activeBgRes: Int
    )

    private data class WallpaperThemeInfo(
        val primaryColor: Int,
        val secondaryColor: Int,
        val isLightWallpaper: Boolean
    )

    // Cache the tiny 64x64 frosted micro-grain pattern across widget updates.
    @Volatile
    private var cachedNoiseBitmap: Bitmap? = null

    fun paletteForPrayer(key: String): PrayerPalette {
        return when (key) {
            "fajr" -> PrayerPalette(
                accentColor = Color.parseColor("#93B8FF"),
                nameTintColor = Color.parseColor("#B5CEFF"),
                activeBgRes = R.drawable.widget_prayer_active_fajr
            )
            "sunrise" -> PrayerPalette(
                accentColor = Color.parseColor("#FFAB85"),
                nameTintColor = Color.parseColor("#FFC4A6"),
                activeBgRes = R.drawable.widget_prayer_active_sunrise
            )
            "dhuhr" -> PrayerPalette(
                accentColor = Color.parseColor("#6FD4FF"),
                nameTintColor = Color.parseColor("#9EE2FF"),
                activeBgRes = R.drawable.widget_prayer_active_dhuhr
            )
            "asr" -> PrayerPalette(
                accentColor = Color.parseColor("#FFBA69"),
                nameTintColor = Color.parseColor("#FFD094"),
                activeBgRes = R.drawable.widget_prayer_active_asr
            )
            "maghrib" -> PrayerPalette(
                accentColor = Color.parseColor("#FF8585"),
                nameTintColor = Color.parseColor("#FFA8A8"),
                activeBgRes = R.drawable.widget_prayer_active_maghrib
            )
            "isha" -> PrayerPalette(
                accentColor = Color.parseColor("#A8B4FF"),
                nameTintColor = Color.parseColor("#C4CCFF"),
                activeBgRes = R.drawable.widget_prayer_active_isha
            )
            else -> PrayerPalette(
                accentColor = Color.parseColor("#FFE08A"),
                nameTintColor = Color.parseColor("#FFE9A7"),
                activeBgRes = R.drawable.widget_prayer_item_active_bg
            )
        }
    }

    fun resolveWidgetPixelSize(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        defaultWidthDp: Int,
        defaultHeightDp: Int
    ): Pair<Int, Int> {
        val options = try {
            appWidgetManager.getAppWidgetOptions(appWidgetId)
        } catch (_: Throwable) {
            null
        }
        val minW = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) ?: 0
        val minH = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0) ?: 0

        val widthDp = if (minW > 0) minW else defaultWidthDp
        val heightDp = if (minH > 0) minH else defaultHeightDp

        val density = context.resources.displayMetrics.density.coerceIn(1f, 3f)
        var pxW = (widthDp * density).roundToInt().coerceAtLeast(160)
        var pxH = (heightDp * density).roundToInt().coerceAtLeast(120)

        // Cap bitmap dimensions so RemoteViews Binder IPC stays lightweight & fast.
        val maxEdge = 380f
        val scale = min(1f, maxEdge / max(pxW, pxH).toFloat())
        pxW = (pxW * scale).roundToInt().coerceAtLeast(120)
        pxH = (pxH * scale).roundToInt().coerceAtLeast(96)
        return pxW to pxH
    }

    fun createGlassBackdropBitmap(
        context: Context,
        widthPx: Int,
        heightPx: Int,
        prayerAccentColor: Int
    ): Bitmap {
        val w = widthPx.coerceAtLeast(120)
        val h = heightPx.coerceAtLeast(96)
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val wallpaper = readWallpaperTheme(context)

        // Adaptive smoked-frosted base so the wallpaper shines through clearly
        // while keeping white & pastel prayer text crisp on bright wallpapers.
        val baseTopAlpha = if (wallpaper.isLightWallpaper) 152 else 98
        val baseBottomAlpha = if (wallpaper.isLightWallpaper) 128 else 78

        val deepGlassTint = blendColor(
            Color.parseColor("#0A1D1B"),
            darkenForGlass(wallpaper.primaryColor),
            0.34f
        )
        val deepGlassTintAlt = blendColor(
            Color.parseColor("#112926"),
            darkenForGlass(wallpaper.secondaryColor),
            0.30f
        )

        val basePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, w.toFloat(), h.toFloat(),
                intArrayOf(
                    withAlpha(deepGlassTint, baseTopAlpha),
                    withAlpha(deepGlassTintAlt, baseBottomAlpha)
                ),
                floatArrayOf(0f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), basePaint)

        // 1. Primary wallpaper reflection bloom (top-right)
        val primaryGlow = lightenForReflection(wallpaper.primaryColor)
        val glow1Paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.82f, h * 0.14f, max(w, h) * 0.72f,
                intArrayOf(
                    withAlpha(primaryGlow, if (wallpaper.isLightWallpaper) 54 else 68),
                    withAlpha(primaryGlow, 18),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.55f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), glow1Paint)

        // 2. Secondary wallpaper reflection bloom (bottom-left)
        val secondaryGlow = lightenForReflection(wallpaper.secondaryColor)
        val glow2Paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.16f, h * 0.88f, max(w, h) * 0.68f,
                intArrayOf(
                    withAlpha(secondaryGlow, if (wallpaper.isLightWallpaper) 46 else 58),
                    withAlpha(secondaryGlow, 14),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.55f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), glow2Paint)

        // 3. Subtle upcoming-prayer sky aura (top-left)
        val prayerGlowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.25f, h * 0.12f, max(w, h) * 0.58f,
                intArrayOf(
                    withAlpha(prayerAccentColor, 42),
                    withAlpha(prayerAccentColor, 10),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.55f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), prayerGlowPaint)

        // 4. Diagonal specular glass highlight (mimics frosted BackdropFilter refraction)
        val sheenPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, w * 0.9f, h.toFloat(),
                intArrayOf(
                    Color.argb(56, 255, 255, 255),
                    Color.argb(14, 255, 255, 255),
                    Color.argb(6, 255, 255, 255),
                    Color.argb(24, 255, 255, 255)
                ),
                floatArrayOf(0f, 0.34f, 0.68f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), sheenPaint)

        // 5. Fine frosted micro-grain texture for realistic etched glass feel
        val noisePaint = Paint().apply {
            shader = BitmapShader(
                getOrCreateNoiseBitmap(),
                Shader.TileMode.REPEAT,
                Shader.TileMode.REPEAT
            )
            alpha = 18
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), noisePaint)

        return bitmap
    }

    private fun readWallpaperTheme(context: Context): WallpaperThemeInfo {
        val fallbackPrimary = Color.parseColor("#1E8B6F")
        val fallbackSecondary = Color.parseColor("#D4AF37")

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            try {
                val wm = WallpaperManager.getInstance(context)
                val colors = wm.getWallpaperColors(WallpaperManager.FLAG_SYSTEM)
                if (colors != null) {
                    val primary = colors.primaryColor.toArgb()
                    val secondary = colors.secondaryColor?.toArgb()
                        ?: colors.tertiaryColor?.toArgb()
                        ?: primary
                    val hints = colors.colorHints
                    val supportsDarkText =
                        (hints and WallpaperColors.HINT_SUPPORTS_DARK_TEXT) != 0
                    return WallpaperThemeInfo(
                        primaryColor = primary,
                        secondaryColor = secondary,
                        isLightWallpaper = supportsDarkText || perceivedLuminance(primary) > 0.58f
                    )
                }
            } catch (_: Throwable) {
                // Fall back to Material You system tokens or default emerald/gold glass.
            }
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                val accent1 = context.getColor(android.R.color.system_accent1_300)
                val accent2 = context.getColor(android.R.color.system_accent2_300)
                val neutralBg = context.getColor(android.R.color.system_neutral1_100)
                val isNight = (context.resources.configuration.uiMode and
                    android.content.res.Configuration.UI_MODE_NIGHT_MASK) ==
                    android.content.res.Configuration.UI_MODE_NIGHT_YES
                return WallpaperThemeInfo(
                    primaryColor = accent1,
                    secondaryColor = accent2,
                    isLightWallpaper = !isNight && perceivedLuminance(neutralBg) > 0.6f
                )
            } catch (_: Throwable) {
                // Ignore and use fallback.
            }
        }

        return WallpaperThemeInfo(
            primaryColor = fallbackPrimary,
            secondaryColor = fallbackSecondary,
            isLightWallpaper = false
        )
    }

    private fun withAlpha(color: Int, alpha: Int): Int {
        return Color.argb(
            alpha.coerceIn(0, 255),
            Color.red(color),
            Color.green(color),
            Color.blue(color)
        )
    }

    private fun blendColor(color1: Int, color2: Int, ratio: Float): Int {
        val inv = 1f - ratio
        val r = (Color.red(color1) * inv + Color.red(color2) * ratio).roundToInt()
        val g = (Color.green(color1) * inv + Color.green(color2) * ratio).roundToInt()
        val b = (Color.blue(color1) * inv + Color.blue(color2) * ratio).roundToInt()
        return Color.rgb(r.coerceIn(0, 255), g.coerceIn(0, 255), b.coerceIn(0, 255))
    }

    private fun perceivedLuminance(color: Int): Float {
        return (0.299f * Color.red(color) +
            0.587f * Color.green(color) +
            0.114f * Color.blue(color)) / 255f
    }

    private fun darkenForGlass(color: Int): Int {
        val hsv = FloatArray(3)
        Color.colorToHSV(color, hsv)
        hsv[1] = (hsv[1] * 0.72f).coerceIn(0.10f, 0.65f)
        hsv[2] = hsv[2].coerceIn(0.12f, 0.28f)
        return Color.HSVToColor(hsv)
    }

    private fun lightenForReflection(color: Int): Int {
        val hsv = FloatArray(3)
        Color.colorToHSV(color, hsv)
        hsv[1] = (hsv[1] * 0.85f).coerceIn(0.20f, 0.85f)
        hsv[2] = hsv[2].coerceIn(0.62f, 0.94f)
        return Color.HSVToColor(hsv)
    }

    private fun getOrCreateNoiseBitmap(): Bitmap {
        cachedNoiseBitmap?.let { if (!it.isRecycled) return it }
        val size = 64
        val noise = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val pixels = IntArray(size * size)
        var seed = 0x5DEECE66DL
        for (i in pixels.indices) {
            seed = (seed * 0x5DEECE66DL + 0xBL) and ((1L shl 48) - 1)
            val v = ((seed ushr 40) and 0xFFL).toInt()
            val lum = if (v > 128) 255 else 0
            val a = ((v and 0x3F) + 16).coerceAtMost(90)
            pixels[i] = Color.argb(a, lum, lum, lum)
        }
        noise.setPixels(pixels, 0, size, 0, 0, size, size)
        cachedNoiseBitmap = noise
        return noise
    }
}
