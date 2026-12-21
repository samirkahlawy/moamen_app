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
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat

class CustomAzanService : Service() {

    companion object {
        const val ACTION_START_AZAN = "com.samirkahlawy.moamenpro.ACTION_START_CUSTOM_AZAN"
        const val ACTION_STOP_AZAN = "com.samirkahlawy.moamenpro.ACTION_STOP_CUSTOM_AZAN"

        private const val CHANNEL_ID = "azan_custom_playback_channel_v1"
        private const val CHANNEL_NAME = "تنبيهات الأذان (صوت مخصص)"
        private const val CHANNEL_DESC = "تشغيل صوت الأذان المختار عند دخول وقت الصلاة"
        private const val NOTIFICATION_ID = 74001
    }

    private var mediaPlayer: MediaPlayer? = null
    private var currentPrayerName: String = "الصلاة"

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP_AZAN -> {
                stopPlaybackAndDismiss()
                return START_NOT_STICKY
            }
            ACTION_START_AZAN, null -> {
                currentPrayerName =
                    intent?.getStringExtra(CustomAzanScheduler.EXTRA_PRAYER_NAME) ?: "الصلاة"
                ensureChannel()
                val notification = buildNotification(currentPrayerName, includeStopAction = true)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    startForeground(
                        NOTIFICATION_ID,
                        notification,
                        ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                    )
                } else {
                    startForeground(NOTIFICATION_ID, notification)
                }
                startAzanAudio()
                return START_NOT_STICKY
            }
            else -> return START_NOT_STICKY
        }
    }

    private fun startAzanAudio() {
        releasePlayer()

        val customPath = CustomAzanScheduler.getCustomAzanPath(this)
        val alarmAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()

        var started = false
        if (customPath != null) {
            try {
                val player = MediaPlayer().apply {
                    setAudioAttributes(alarmAttributes)
                    setDataSource(customPath)
                    setOnCompletionListener { finishPlaybackKeepNotification() }
                    setOnErrorListener { _, _, _ ->
                        playFallbackDefaultAzan(alarmAttributes)
                        true
                    }
                    prepare()
                    start()
                }
                mediaPlayer = player
                started = true
            } catch (_: Exception) {
                releasePlayer()
            }
        }

        if (!started) {
            playFallbackDefaultAzan(alarmAttributes)
        }
    }

    private fun playFallbackDefaultAzan(alarmAttributes: AudioAttributes) {
        releasePlayer()
        try {
            val afd = resources.openRawResourceFd(R.raw.d) ?: run {
                finishPlaybackKeepNotification()
                return
            }
            val player = MediaPlayer().apply {
                setAudioAttributes(alarmAttributes)
                setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
                setOnCompletionListener { finishPlaybackKeepNotification() }
                setOnErrorListener { _, _, _ ->
                    finishPlaybackKeepNotification()
                    true
                }
                prepare()
                start()
            }
            mediaPlayer = player
        } catch (_: Exception) {
            finishPlaybackKeepNotification()
        }
    }

    private fun finishPlaybackKeepNotification() {
        releasePlayer()
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val completedNotification = buildNotification(currentPrayerName, includeStopAction = false)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_DETACH)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(false)
        }
        manager.notify(NOTIFICATION_ID, completedNotification)
        stopSelf()
    }

    private fun stopPlaybackAndDismiss() {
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
            mediaPlayer?.let {
                if (it.isPlaying) it.stop()
                it.release()
            }
        } catch (_: Exception) {
        } finally {
            mediaPlayer = null
        }
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return

        val channel = NotificationChannel(
            CHANNEL_ID,
            CHANNEL_NAME,
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = CHANNEL_DESC
            setSound(null, null)
            enableVibration(true)
            setBypassDnd(true)
        }
        manager.createNotificationChannel(channel)
    }

    private fun buildNotification(prayerName: String, includeStopAction: Boolean): Notification {
        val openAppIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPendingIntent = PendingIntent.getActivity(
            this,
            0,
            openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("حان الآن موعد صلاة $prayerName")
            .setContentText("أرحنا بها يا بلال.. دخل الآن وقت صلاة $prayerName حسب توقيتك المحلي.")
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(openPendingIntent)
            .setAutoCancel(!includeStopAction)
            .setOngoing(includeStopAction)
            .setSilent(true)

        if (includeStopAction) {
            val stopIntent = Intent(this, CustomAzanService::class.java).apply {
                action = ACTION_STOP_AZAN
            }
            val stopPendingIntent = PendingIntent.getService(
                this,
                1,
                stopIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            builder.addAction(
                android.R.drawable.ic_media_pause,
                "إيقاف الأذان",
                stopPendingIntent
            )
        }

        return builder.build()
    }

    override fun onDestroy() {
        releasePlayer()
        super.onDestroy()
    }
}
