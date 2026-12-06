package com.neruaka.glycoband

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Spike service: sends a fake reading (123 mg/dL) every 30 s to the band app. */
class BridgeService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private val retry = RetryPolicy()
    private val dedup = ReadingDeduplicator()
    private lateinit var sender: BandSender
    private var retryToken = 0

    private val tick = object : Runnable {
        override fun run() {
            sendNow()
            handler.postDelayed(this, INTERVAL_MS)
        }
    }

    override fun onCreate() {
        super.onCreate()
        sender = BandSender(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                handler.removeCallbacksAndMessages(null)
                BridgeStatus.update { it.copy(running = false) }
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
            ACTION_SEND_NOW -> sendNow()
            else -> {
                startInForeground()
                BridgeStatus.update { it.copy(running = true) }
                handler.removeCallbacks(tick)
                handler.post(tick)
            }
        }
        return START_STICKY
    }

    private fun sendNow() {
        val reading = GlucoseReading(sgv = 123, trend = "Flat", delta = 0, ts = System.currentTimeMillis())
        attempt(reading, 0)
    }

    private fun attempt(reading: GlucoseReading, n: Int) {
        if (!dedup.shouldSend(reading.ts)) {
            Log.i(BandSender.TAG, "skip duplicate ts=${reading.ts}")
            return
        }
        val token = ++retryToken
        sender.send(reading) { result ->
            val now = SimpleDateFormat("HH:mm:ss", Locale.US).format(Date())
            if (result.ok) {
                dedup.markSent(reading.ts)
                BridgeStatus.update { it.copy(lastSend = "$now OK") }
                return@send
            }
            BridgeStatus.update { it.copy(lastSend = "$now FAIL ${result.error}") }
            val delay = retry.delayFor(n) ?: return@send
            handler.postDelayed({
                if (token == retryToken) attempt(reading, n + 1)
            }, delay)
        }
    }

    private fun startInForeground() {
        val nm = getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(
            NotificationChannel(CHANNEL, "Bridge", NotificationManager.IMPORTANCE_LOW)
        )
        val open = android.app.PendingIntent.getActivity(
            this, 0, Intent(this, MainActivity::class.java),
            android.app.PendingIntent.FLAG_IMMUTABLE
        )
        val n: Notification = Notification.Builder(this, CHANNEL)
            .setContentTitle("Glyco Bridge")
            .setContentText("Sending to the band")
            .setSmallIcon(android.R.drawable.stat_notify_sync)
            .setContentIntent(open)
            .setOngoing(true)
            .build()
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(1, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE)
        } else {
            startForeground(1, n)
        }
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        BridgeStatus.update { it.copy(running = false) }
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        private const val CHANNEL = "bridge"
        private const val INTERVAL_MS = 30_000L
        const val ACTION_STOP = "com.neruaka.glycoband.STOP"
        const val ACTION_SEND_NOW = "com.neruaka.glycoband.SEND_NOW"

        fun start(ctx: Context) = ctx.startForegroundService(Intent(ctx, BridgeService::class.java))
        fun stop(ctx: Context) =
            ctx.startService(Intent(ctx, BridgeService::class.java).setAction(ACTION_STOP))
        fun sendNow(ctx: Context) =
            ctx.startService(Intent(ctx, BridgeService::class.java).setAction(ACTION_SEND_NOW))
    }
}
