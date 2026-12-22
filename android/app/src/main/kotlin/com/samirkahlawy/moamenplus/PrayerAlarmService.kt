package com.samirkahlawy.moamenpro

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import androidx.core.app.NotificationCompat
import java.io.File

class PrayerAlarmService : Service() {
    companion object {
        const val ACTION_START = "com.samirkahlawy.moamenplus.PRAYER_ALARM_START"
        const val ACTION_STOP = "com.samirkahlawy.moamenplus.PRAYER_ALARM_STOP"
        private const val CHANNEL_ID = "prayer_alarm_full_sound_v1"
        private const val NOTIFICATION_ID = 82001
    }

    private var player: MediaPlayer? = null
    private var titleText = "منبّه الصلاة"

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopAlarm()
            return START_NOT_STICKY
        }

        titleText = intent?.getStringExtra(PrayerAlarmScheduler.EXTRA_TITLE) ?: "منبّه الصلاة"
        ensureChannel()
        val notification = buildNotification(true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        play(intent)
        return START_NOT_STICKY
    }

    private fun play(intent: Intent?) {
        releasePlayer()
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()

        val tone = intent?.getStringExtra(PrayerAlarmScheduler.EXTRA_TONE) ?: "system"
        val customPath = intent?.getStringExtra(PrayerAlarmScheduler.EXTRA_PATH)
        var started = false

        if (tone == "custom" && !customPath.isNullOrBlank()) {
            val file = File(customPath)
            if (file.exists() && file.length() > 0) {
                started = tryStart { player ->
                    player.setDataSource(customPath)
                }
            }
        }

        if (!started && tone in setOf("dawn", "bells", "pulse")) {
            started = tryStartGenerated(tone, attributes)
        } else if (!started && tone == "adhan") {
            started = tryStartRaw(R.raw.d, attributes)
        } else if (!started && tone == "salawat") {
            started = tryStartRaw(R.raw.salawat, attributes)
        }

        if (!started) {
            started = tryStartSystemAlarm(attributes)
        }
        if (!started) finishAlarm()
    }

    private fun tryStartGenerated(toneId: String, attributes: AudioAttributes): Boolean {
        val file = AlarmToneGenerator.getFile(this, toneId) ?: return false
        return tryStartMedia(attributes, { it.setDataSource(file.absolutePath) }, looping = true)
    }

    private fun tryStart(configure: (MediaPlayer) -> Unit): Boolean {
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()
        return tryStartMedia(attributes, configure)
    }

    private fun tryStartMedia(
        attributes: AudioAttributes,
        configure: (MediaPlayer) -> Unit,
        looping: Boolean = true
    ): Boolean =
        try {
            val media = MediaPlayer()
            media.setAudioAttributes(attributes)
            configure(media)
            media.isLooping = looping
            if (!looping) media.setOnCompletionListener { finishAlarm() }
            media.setOnErrorListener { _, _, _ ->
                if (!tryStartSystemAlarm(attributes)) finishAlarm()
                true
            }
            media.prepare()
            media.start()
            player = media
            true
        } catch (_: Exception) {
            false
        }

    private fun tryStartRaw(rawId: Int, attributes: AudioAttributes): Boolean =
        try {
            val afd = resources.openRawResourceFd(rawId) ?: return false
            tryStartMedia(
                attributes = attributes,
                configure = { media ->
                    media.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                }
            ).also {
                afd.close()
            }
        } catch (_: Exception) {
            false
        }

    private fun tryStartSystemAlarm(attributes: AudioAttributes): Boolean {
        val uri: Uri? = Settings.System.DEFAULT_ALARM_ALERT_URI
        if (uri == null) return false
        return tryStartMedia(
            attributes = attributes,
            configure = { media ->
                media.setDataSource(this, uri)
            }
        )
    }

    private fun finishAlarm() {
        releasePlayer()
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val completed = buildNotification(false)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_DETACH)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(false)
        }
        manager.notify(NOTIFICATION_ID, completed)
        stopSelf()
    }

    private fun stopAlarm() {
        releasePlayer()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.cancel(NOTIFICATION_ID)
        stopSelf()
    }

    private fun releasePlayer() {
        try {
            player?.let {
                if (it.isPlaying) it.stop()
                it.release()
            }
        } catch (_: Exception) {
        } finally {
            player = null
        }
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "منبّه صلاة",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "صوت المنبّه المختار"
            setSound(null, null)
            enableVibration(false)
            setBypassDnd(true)
        }
        manager.createNotificationChannel(channel)
    }

    private fun buildNotification(ringing: Boolean): Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPending = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(titleText)
            .setContentText(if (ringing) "إنهاء المنبّه" else "تم تشغيل المنبّه")
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(openPending)
            .setSilent(true)
            .setOngoing(ringing)
            .setAutoCancel(!ringing)

        if (ringing) {
            val stopIntent = Intent(this, PrayerAlarmService::class.java).apply {
                action = ACTION_STOP
            }
            val stopPending = PendingIntent.getService(
                this,
                1,
                stopIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            builder.addAction(0, "إيقاف المنبّه", stopPending)
        }
        return builder.build()
    }

    override fun onDestroy() {
        releasePlayer()
        super.onDestroy()
    }
}
