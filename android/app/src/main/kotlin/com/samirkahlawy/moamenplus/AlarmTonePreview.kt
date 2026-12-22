package com.samirkahlawy.moamenpro

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Handler
import android.os.Looper
import java.io.File

/**
 * معاينة نغمة المنبّه من غير جدولة ولا خدمة.
 *
 * نفس مسار الصوت ونفس النغمة اللي [PrayerAlarmService] بيشغّل بيها المنبّه
 * (USAGE_ALARM)، فاللي بيسمعه في المعاينة هو اللي هيصحى عليه فعلاً.
 * فيه سقف زمني وبيسكت لوحده، عشان مايفضلش يرن لو الشاشة اتقفلت أو انهارت.
 */
object AlarmTonePreview {

    private const val MAX_PREVIEW_MILLIS = 15_000L

    private var player: MediaPlayer? = null
    private val handler = Handler(Looper.getMainLooper())
    private var stopper: Runnable? = null

    fun play(context: Context, toneId: String?, customPath: String?): Boolean {
        stop()
        val app = context.applicationContext
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()

        val started = when {
            toneId == "custom" && !customPath.isNullOrBlank() -> {
                val file = File(customPath)
                if (file.exists() && file.length() > 0) {
                    start(attributes) { it.setDataSource(customPath) }
                } else {
                    false
                }
            }
            toneId == "dawn" || toneId == "bells" || toneId == "pulse" ->
                startGenerated(app, toneId, attributes)
            toneId == "adhan" -> startRaw(app, R.raw.d, attributes)
            toneId == "salawat" -> startRaw(app, R.raw.salawat, attributes)
            else -> startSystemAlarm(app, attributes)
        }

        if (!started) return false

        stopper = Runnable { stop() }.also {
            handler.postDelayed(it, MAX_PREVIEW_MILLIS)
        }
        return true
    }

    fun stop() {
        stopper?.let { handler.removeCallbacks(it) }
        stopper = null
        player?.let { media ->
            try {
                if (media.isPlaying) media.stop()
            } catch (_: Throwable) {
                // اللاعب اتقفل خلاص.
            }
            try {
                media.release()
            } catch (_: Throwable) {
                // تجاهل.
            }
        }
        player = null
    }

    private fun startRaw(context: Context, resId: Int, attributes: AudioAttributes): Boolean =
        start(attributes) { media ->
            val afd = context.resources.openRawResourceFd(resId) ?: error("no raw resource")
            afd.use {
                media.setDataSource(it.fileDescriptor, it.startOffset, it.length)
            }
        }

    private fun startGenerated(context: Context, toneId: String, attributes: AudioAttributes): Boolean {
        val file = AlarmToneGenerator.getFile(context, toneId) ?: return false
        return start(attributes) { it.setDataSource(file.absolutePath) }
    }

    private fun startSystemAlarm(context: Context, attributes: AudioAttributes): Boolean {
        val uri: Uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            ?: return startRaw(context, R.raw.d, attributes)
        return start(attributes) { it.setDataSource(context, uri) }
    }

    private fun start(
        attributes: AudioAttributes,
        configure: (MediaPlayer) -> Unit
    ): Boolean {
        val media = MediaPlayer()
        return try {
            media.setAudioAttributes(attributes)
            configure(media)
            media.isLooping = true
            media.prepare()
            media.start()
            player = media
            true
        } catch (_: Throwable) {
            try {
                media.release()
            } catch (_: Throwable) {
                // تجاهل.
            }
            false
        }
    }
}
