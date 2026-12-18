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
 * Renders an iOS-inspired frosted-glass backdrop bitmap with high blur/frost
 * density (~85% diffusion so raw wallpaper details do not bleed through)
 * paired with soft wallpaper-derived ambient color clouds and sky-inspired
 * accents for each prayer time.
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
        val tertiaryColor: Int,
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
        val maxEdge = 420f
        val scale = min(1f, maxEdge / max(pxW, pxH).toFloat())
        pxW = (pxW * scale).roundToInt().coerceAtLeast(140)
        pxH = (pxH * scale).roundToInt().coerceAtLeast(100)
        return pxW to pxH
    }

    fun createGlassBackdropBitmap(
        context: Context,
        widthPx: Int,
        heightPx: Int,
        prayerAccentColor: Int
    ): Bitmap {
        val w = widthPx.coerceAtLeast(140)
        val h = heightPx.coerceAtLeast(100)
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val wallpaper = readWallpaperTheme(context)

        // 1. High-density frosted base (~83%–88% opacity) so the wallpaper feels
        // softly blurred behind iOS-like dark frosted glass instead of showing
        // sharp background details through the widget.
        val baseTopAlpha = if (wallpaper.isLightWallpaper) 224 else 214
        val baseBottomAlpha = if (wallpaper.isLightWallpaper) 212 else 202

        val deepFrostA = blendColor(
            Color.parseColor("#111926"),
            darkenForGlass(wallpaper.primaryColor),
            0.36f
        )
        val deepFrostB = blendColor(
            Color.parseColor("#16212E"),
            darkenForGlass(wallpaper.secondaryColor),
            0.32f
        )

        val basePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, w.toFloat(), h.toFloat(),
                intArrayOf(
                    withAlpha(deepFrostA, baseTopAlpha),
                    withAlpha(deepFrostB, baseBottomAlpha)
                ),
                floatArrayOf(0f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), basePaint)

        // 2. Soft heavily-blurred wallpaper color blooms (mimics Gaussian-blurred
        // background light bleeding gently through frosted glass).
        val primaryGlow = lightenForReflection(wallpaper.primaryColor)
        val glow1Paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.84f, h * 0.14f, max(w, h) * 0.82f,
                intArrayOf(
                    withAlpha(primaryGlow, if (wallpaper.isLightWallpaper) 56 else 72),
                    withAlpha(primaryGlow, 22),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.52f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), glow1Paint)

        val secondaryGlow = lightenForReflection(wallpaper.secondaryColor)
        val glow2Paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.14f, h * 0.88f, max(w, h) * 0.78f,
                intArrayOf(
                    withAlpha(secondaryGlow, if (wallpaper.isLightWallpaper) 48 else 64),
                    withAlpha(secondaryGlow, 18),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.54f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), glow2Paint)

        val tertiaryGlow = lightenForReflection(wallpaper.tertiaryColor)
        val glow3Paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.52f, h * 0.52f, max(w, h) * 0.70f,
                intArrayOf(
                    withAlpha(tertiaryGlow, 26),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), glow3Paint)

        // 3. Upcoming-prayer sky aura (subtle warm/cool tint on the hero side)
        val prayerGlowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.78f, h * 0.42f, max(w, h) * 0.62f,
                intArrayOf(
                    withAlpha(prayerAccentColor, 48),
                    withAlpha(prayerAccentColor, 14),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.55f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), prayerGlowPaint)

        // 4. Milky frosted diffusion veil ("polar/blur" haze on top of color blooms)
        val frostVeilPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, w * 0.85f, h.toFloat(),
                intArrayOf(
                    Color.argb(44, 240, 246, 255),
                    Color.argb(20, 224, 236, 252),
                    Color.argb(12, 180, 200, 225),
                    Color.argb(28, 12, 18, 28)
                ),
                floatArrayOf(0f, 0.30f, 0.68f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), frostVeilPaint)

        // 5. Soft top specular edge highlight (iOS glass light catch)
        val topHighlightPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, 0f, h * 0.28f,
                intArrayOf(
                    Color.argb(38, 255, 255, 255),
                    Color.argb(10, 255, 255, 255),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.45f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h * 0.28f, topHighlightPaint)

        // 6. Fine frosted micro-grain texture for realistic etched Apple glass feel
        val noisePaint = Paint().apply {
            shader = BitmapShader(
                getOrCreateNoiseBitmap(),
                Shader.TileMode.REPEAT,
                Shader.TileMode.REPEAT
            )
            alpha = 24
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), noisePaint)

        return bitmap
    }

    private fun readWallpaperTheme(context: Context): WallpaperThemeInfo {
        val fallbackPrimary = Color.parseColor("#1E8B6F")
        val fallbackSecondary = Color.parseColor("#3B6FA8")
        val fallbackTertiary = Color.parseColor("#D4AF37")

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            try {
                val wm = WallpaperManager.getInstance(context)
                val colors = wm.getWallpaperColors(WallpaperManager.FLAG_SYSTEM)
                if (colors != null) {
                    val primary = colors.primaryColor.toArgb()
                    val secondary = colors.secondaryColor?.toArgb()
                        ?: colors.tertiaryColor?.toArgb()
                        ?: primary
                    val tertiary = colors.tertiaryColor?.toArgb() ?: secondary
                    val hints = colors.colorHints
                    val supportsDarkText =
                        (hints and WallpaperColors.HINT_SUPPORTS_DARK_TEXT) != 0
                    return WallpaperThemeInfo(
                        primaryColor = primary,
                        secondaryColor = secondary,
                        tertiaryColor = tertiary,
                        isLightWallpaper = supportsDarkText || perceivedLuminance(primary) > 0.58f
                    )
                }
            } catch (_: Throwable) {
                // Fall back to Material You system tokens or default glass palette.
            }
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                val accent1 = context.getColor(android.R.color.system_accent1_300)
                val accent2 = context.getColor(android.R.color.system_accent2_300)
                val accent3 = context.getColor(android.R.color.system_accent3_300)
                val neutralBg = context.getColor(android.R.color.system_neutral1_100)
                val isNight = (context.resources.configuration.uiMode and
                    android.content.res.Configuration.UI_MODE_NIGHT_MASK) ==
                    android.content.res.Configuration.UI_MODE_NIGHT_YES
                return WallpaperThemeInfo(
                    primaryColor = accent1,
                    secondaryColor = accent2,
                    tertiaryColor = accent3,
                    isLightWallpaper = !isNight && perceivedLuminance(neutralBg) > 0.6f
                )
            } catch (_: Throwable) {
                // Ignore and use fallback.
            }
        }

        return WallpaperThemeInfo(
            primaryColor = fallbackPrimary,
            secondaryColor = fallbackSecondary,
            tertiaryColor = fallbackTertiary,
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
        hsv[1] = (hsv[1] * 0.68f).coerceIn(0.10f, 0.60f)
        hsv[2] = hsv[2].coerceIn(0.14f, 0.30f)
        return Color.HSVToColor(hsv)
    }

    private fun lightenForReflection(color: Int): Int {
        val hsv = FloatArray(3)
        Color.colorToHSV(color, hsv)
        hsv[1] = (hsv[1] * 0.78f).coerceIn(0.18f, 0.78f)
        hsv[2] = hsv[2].coerceIn(0.62f, 0.92f)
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
            val a = ((v and 0x3F) + 18).coerceAtMost(96)
            pixels[i] = Color.argb(a, lum, lum, lum)
        }
        noise.setPixels(pixels, 0, size, 0, 0, size, size)
        cachedNoiseBitmap = noise
        return noise
    }
}
