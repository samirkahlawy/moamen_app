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
import android.graphics.RectF
import android.graphics.Shader
import android.os.Build
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Renders a bright, milky-white glassmorphism backdrop inspired by modern
 * frosted acrylic UI cards: soft vibrant color blooms from the wallpaper and
 * upcoming prayer glow gently through a smooth milky-white frosted layer.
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

    @Volatile
    private var cachedNoiseBitmap: Bitmap? = null

    fun paletteForPrayer(key: String): PrayerPalette {
        return when (key) {
            "fajr" -> PrayerPalette(
                accentColor = Color.parseColor("#2563EB"),
                nameTintColor = Color.parseColor("#1D4ED8"),
                activeBgRes = R.drawable.widget_prayer_active_fajr
            )
            "sunrise" -> PrayerPalette(
                accentColor = Color.parseColor("#EA580C"),
                nameTintColor = Color.parseColor("#C2410C"),
                activeBgRes = R.drawable.widget_prayer_active_sunrise
            )
            "dhuhr" -> PrayerPalette(
                accentColor = Color.parseColor("#0284C7"),
                nameTintColor = Color.parseColor("#0369A1"),
                activeBgRes = R.drawable.widget_prayer_active_dhuhr
            )
            "asr" -> PrayerPalette(
                accentColor = Color.parseColor("#D97706"),
                nameTintColor = Color.parseColor("#B45309"),
                activeBgRes = R.drawable.widget_prayer_active_asr
            )
            "maghrib" -> PrayerPalette(
                accentColor = Color.parseColor("#E11D48"),
                nameTintColor = Color.parseColor("#BE123C"),
                activeBgRes = R.drawable.widget_prayer_active_maghrib
            )
            "isha" -> PrayerPalette(
                accentColor = Color.parseColor("#4F46E5"),
                nameTintColor = Color.parseColor("#4338CA"),
                activeBgRes = R.drawable.widget_prayer_active_isha
            )
            else -> PrayerPalette(
                accentColor = Color.parseColor("#0F766E"),
                nameTintColor = Color.parseColor("#115E59"),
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
        val primaryPastel = vibrantPastelForGlass(wallpaper.primaryColor, prayerAccentColor)
        val secondaryPastel = vibrantPastelForGlass(wallpaper.secondaryColor, prayerAccentColor)
        val prayerPastel = vibrantPastelForGlass(prayerAccentColor, prayerAccentColor)

        // 1. Soft translucent milky base so the glass stays bright and airy
        // while keeping ~14–22% ambient translucency on the home screen.
        val baseAlpha = if (wallpaper.isLightWallpaper) 186 else 208
        val baseTintA = blendColor(Color.parseColor("#FFFFFF"), primaryPastel, 0.14f)
        val baseTintB = blendColor(Color.parseColor("#F5F8FC"), secondaryPastel, 0.16f)

        val basePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, w.toFloat(), h.toFloat(),
                intArrayOf(
                    withAlpha(baseTintA, baseAlpha),
                    withAlpha(baseTintB, (baseAlpha - 10).coerceAtLeast(170))
                ),
                floatArrayOf(0f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), basePaint)

        // 2. Dreamy blurred color blooms glowing gently inside the glass
        // (matching vibrant blurred blobs behind milky frosted acrylic).
        val centerBloomPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.36f, h * 0.54f, max(w, h) * 0.68f,
                intArrayOf(
                    withAlpha(prayerPastel, 118),
                    withAlpha(prayerPastel, 54),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.54f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), centerBloomPaint)

        val secondaryBloomPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.78f, h * 0.30f, max(w, h) * 0.64f,
                intArrayOf(
                    withAlpha(primaryPastel, 92),
                    withAlpha(primaryPastel, 32),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.52f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), secondaryBloomPaint)

        val accentBloomPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.16f, h * 0.78f, max(w, h) * 0.56f,
                intArrayOf(
                    withAlpha(secondaryPastel, 84),
                    withAlpha(secondaryPastel, 24),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.55f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), accentBloomPaint)

        // 3. Corner-weighted milky-white frost veil (bright frosted corners +
        // softer translucent middle so color blooms glow cleanly through).
        val topLeftFrostPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.10f, h * 0.06f, max(w, h) * 0.58f,
                intArrayOf(
                    Color.argb(176, 255, 255, 255),
                    Color.argb(72, 255, 255, 255),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.48f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), topLeftFrostPaint)

        val bottomRightFrostPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                w * 0.94f, h * 0.92f, max(w, h) * 0.54f,
                intArrayOf(
                    Color.argb(190, 255, 255, 255),
                    Color.argb(82, 255, 255, 255),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.45f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), bottomRightFrostPaint)

        // 4. Overall soft milky haze so all edges look smoothly frosted
        val milkyWashPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, w.toFloat(), h.toFloat(),
                intArrayOf(
                    Color.argb(68, 255, 255, 255),
                    Color.argb(34, 255, 255, 255),
                    Color.argb(74, 255, 255, 255)
                ),
                floatArrayOf(0f, 0.5f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), milkyWashPaint)

        // 5. Silky micro-grain for tactile frosted-acrylic finish
        val noisePaint = Paint().apply {
            shader = BitmapShader(
                getOrCreateNoiseBitmap(),
                Shader.TileMode.REPEAT,
                Shader.TileMode.REPEAT
            )
            alpha = 12
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), noisePaint)

        return bitmap
    }

    /** نسبة البلور/الحليب الافتراضية لويدجت الزجاج (0 = شفاف، 1 = حليب كثيف). */
    const val DEFAULT_GLASS_BLUR_RATIO = 0.62f

    /**
     * خلفية "زجاج سائل" بستايل iOS 26 للويدجت.
     *
     * خطوات الرسم:
     * 1. طبقة ألوان صغيرة (مقاسها بيتحدد من [blurRatio]) فيها بقع ألوان من
     *    ورق الحائط + لون الويدجت.
     * 2. تكبيرها لمقاس الويدجت بفلتر ناعم — ده بلور حقيقي (box blur) على
     *    طبقة الألوان، مش على ورق الحائط.
     * 3. ستارة حليبية شفافة قوتها بتزيد مع [blurRatio].
     * 4. لمعة قطرية على الحرف الشمال فوق + ظل خفيف تحت + إضاءة داخلية على
     *    الحدود = إحساس العمق بتاع الزجاج.
     * 5. نويز ناعم جداً يكسر البلاطة.
     *
     * صريح: ورق الحائط اللي ورا الويدجت مش بيتبلور — RemoteViews مبيدعمش ده.
     */
    fun createLiquidGlassBitmap(
        context: Context,
        widthPx: Int,
        heightPx: Int,
        accentColor: Int,
        blurRatio: Float = DEFAULT_GLASS_BLUR_RATIO
    ): Bitmap {
        val w = widthPx.coerceAtLeast(140)
        val h = heightPx.coerceAtLeast(100)
        val ratio = blurRatio.coerceIn(0f, 1f)
        val density = context.resources.displayMetrics.density.coerceIn(1f, 3f)
        val radius = 24f * density

        val wallpaper = readWallpaperTheme(context)
        val primaryPastel = vibrantPastelForGlass(wallpaper.primaryColor, accentColor)
        val secondaryPastel = vibrantPastelForGlass(wallpaper.secondaryColor, accentColor)
        val accentPastel = vibrantPastelForGlass(accentColor, accentColor)

        // 1) طبقة ألوان مصغّرة: كل ما [blurRatio] يزيد، التصغير يزيد = بلور أقوى.
        val downscale = (3f + ratio * 11f).roundToInt().coerceIn(3, 16)
        val smallW = (w / downscale).coerceAtLeast(24)
        val smallH = (h / downscale).coerceAtLeast(18)
        val small = Bitmap.createBitmap(smallW, smallH, Bitmap.Config.ARGB_8888)
        val smallCanvas = Canvas(small)
        val sf = max(smallW, smallH).toFloat()

        val baseTint = blendColor(Color.WHITE, primaryPastel, 0.20f)
        smallCanvas.drawColor(withAlpha(baseTint, 255))

        smallCanvas.drawCircle(
            smallW * 0.34f, smallH * 0.60f, sf * 0.72f,
            Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(accentPastel, 150) }
        )
        smallCanvas.drawCircle(
            smallW * 0.82f, smallH * 0.26f, sf * 0.62f,
            Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(primaryPastel, 132) }
        )
        smallCanvas.drawCircle(
            smallW * 0.14f, smallH * 0.88f, sf * 0.58f,
            Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(secondaryPastel, 122) }
        )

        // 2) تكبير بفلتر = بلور حقيقي على طبقة الألوان.
        val blurred = Bitmap.createScaledBitmap(small, w, h, true)
        small.recycle()

        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val bitmapPaint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        canvas.drawBitmap(blurred, 0f, 0f, bitmapPaint)
        blurred.recycle()

        // 3) ستارة حليبية: قوتها من [blurRatio].
        val milkAlpha = (96 + ratio * 124).toInt().coerceIn(96, 220)
        val milkPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, w.toFloat(), h.toFloat(),
                intArrayOf(
                    Color.argb(milkAlpha, 255, 255, 255),
                    Color.argb((milkAlpha * 0.74f).toInt(), 255, 255, 255),
                    Color.argb((milkAlpha * 0.88f).toInt(), 255, 255, 255)
                ),
                floatArrayOf(0f, 0.52f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), milkPaint)

        // 4) لمعة قطرية على الحرف الشمال فوق.
        val sheenPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                -w * 0.12f, -h * 0.12f, w * 0.92f, h * 0.88f,
                intArrayOf(
                    Color.argb(150, 255, 255, 255),
                    Color.argb(34, 255, 255, 255),
                    Color.TRANSPARENT
                ),
                floatArrayOf(0f, 0.32f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), sheenPaint)

        // ظل خفيف تحت يدّي إحساس بالعمق.
        val bottomShadePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, h * 0.55f, 0f, h.toFloat(),
                intArrayOf(Color.TRANSPARENT, Color.argb(30, 15, 23, 42)),
                floatArrayOf(0f, 1f),
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawRect(0f, h * 0.55f, w.toFloat(), h.toFloat(), bottomShadePaint)

        // 5) حدود الزجاج: خط فاتح خارجي + خط أرفع جواه.
        val rect = RectF(0f, 0f, w.toFloat(), h.toFloat())
        val innerRect = RectF(
            1.6f * density,
            1.6f * density,
            w - 1.6f * density,
            h - 1.6f * density
        )
        val edgePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 2.2f * density
            color = Color.argb(190, 255, 255, 255)
        }
        canvas.drawRoundRect(rect, radius, radius, edgePaint)
        edgePaint.strokeWidth = 1.1f * density
        edgePaint.color = Color.argb(96, 255, 255, 255)
        canvas.drawRoundRect(innerRect, radius, radius, edgePaint)

        // 6) نويز ناعم.
        val noisePaint = Paint().apply {
            shader = BitmapShader(
                getOrCreateNoiseBitmap(),
                Shader.TileMode.REPEAT,
                Shader.TileMode.REPEAT
            )
            alpha = 10
        }
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), noisePaint)

        return bitmap
    }

    private fun readWallpaperTheme(context: Context): WallpaperThemeInfo {
        val fallbackPrimary = Color.parseColor("#FF7594")
        val fallbackSecondary = Color.parseColor("#7DD3FC")
        val fallbackTertiary = Color.parseColor("#FDE68A")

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
                // Fall back to Material You tokens or pastel fallback.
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
            isLightWallpaper = true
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

    /**
     * Lifts dark or desaturated wallpaper colors into luminous pastels so the
     * frosted white card always glows softly rather than turning muddy grey.
     */
    private fun vibrantPastelForGlass(color: Int, fallbackTint: Int): Int {
        val hsv = FloatArray(3)
        Color.colorToHSV(color, hsv)
        if (hsv[1] < 0.14f) {
            return vibrantPastelForGlass(fallbackTint, fallbackTint)
        }
        hsv[1] = hsv[1].coerceIn(0.35f, 0.78f)
        hsv[2] = hsv[2].coerceIn(0.82f, 0.98f)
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
            val lum = if (v > 128) 255 else 220
            val a = ((v and 0x2F) + 12).coerceAtMost(72)
            pixels[i] = Color.argb(a, lum, lum, lum)
        }
        noise.setPixels(pixels, 0, size, 0, 0, size, size)
        cachedNoiseBitmap = noise
        return noise
    }
}

