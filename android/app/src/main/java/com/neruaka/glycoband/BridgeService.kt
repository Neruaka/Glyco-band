package com.neruaka.glycoband

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.util.Log
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Foreground service: receives xDrip+ readings and publishes each new one to Gadgetbridge as weather.
 * The XMS path ([BandSender]) is kept in the repository as evidence of the phase 4 spike (ADR-14)
 * but is not called from here.
 */
class BridgeService : Service() {
    private lateinit var publisher: WeatherPublisher
    private val dedup = ReadingDeduplicator()
    private var receiver: XdripReceiver? = null

    override fun onCreate() {
        super.onCreate()
        publisher = WeatherPublisher(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                setEnabled(this, false)
                unregister()
                BridgeStatus.update { it.copy(running = false) }
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
            ACTION_PUBLISH -> {
                startInForeground()
                handle(
                    GlucoseReading(
                        sgv = intent.getIntExtra(EXTRA_SGV, 0),
                        trend = intent.getStringExtra(EXTRA_TREND) ?: "",
                        delta = 0,
                        ts = intent.getLongExtra(EXTRA_TS, System.currentTimeMillis()),
                    )
                )
            }
            else -> {
                setEnabled(this, true)
                startInForeground()
                register()
                BridgeStatus.update {
                    it.copy(running = true, gadgetbridge = if (publisher.isGadgetbridgeInstalled()) "installed" else "not installed")
                }
            }
        }
        return START_STICKY
    }

    private fun register() {
        if (receiver != null) return
        val r = XdripReceiver { reading -> handle(reading) }
        val filter = IntentFilter().apply {
            addAction(XdripIntents.ACTION_BG_ESTIMATE)
            addAction(XdripIntents.ACTION_BG_ESTIMATE_NO_DATA)
        }
        // xDrip+ is another app, so the receiver must be exported.
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(r, filter, Context.RECEIVER_EXPORTED)
        else registerReceiver(r, filter)
        receiver = r
        Log.i(BandSender.TAG, "listening for xDrip+ broadcasts")
    }

    private fun unregister() {
        receiver?.let { unregisterReceiver(it) }
        receiver = null
    }

    /** One publication per new reading; null means xDrip+ had no usable value. */
    private fun handle(reading: GlucoseReading?) {
        val now = System.currentTimeMillis()
        val payload: WeatherPayload
        if (reading == null) {
            payload = WeatherEncoder.noData(now)
            BridgeStatus.update { it.copy(lastXdrip = "${clock(now)} no data") }
        } else {
            if (!dedup.shouldSend(reading.ts)) {
                Log.i(BandSender.TAG, "skip duplicate ts=${reading.ts}")
                return
            }
            payload = WeatherEncoder.encode(reading)
            BridgeStatus.update { it.copy(lastXdrip = "${clock(now)} ${reading.sgv} ${reading.trend}") }
        }
        val error = publisher.publish(payload)
        if (error == null && reading != null) dedup.markSent(reading.ts)
        BridgeStatus.update {
            it.copy(
                lastPublish = "${clock(now)} " + (error?.let { e -> "FAIL $e" } ?: "OK ${payload.flag}"),
                gadgetbridge = if (publisher.isGadgetbridgeInstalled()) "installed" else "not installed",
            )
        }
    }

    private fun clock(ms: Long) = SimpleDateFormat("HH:mm:ss", Locale.US).format(Date(ms))

    private fun startInForeground() {
        val nm = getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(NotificationChannel(CHANNEL, "Bridge", NotificationManager.IMPORTANCE_LOW))
        val open = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        val n: Notification = Notification.Builder(this, CHANNEL)
            .setContentTitle("Glyco Bridge")
            .setContentText("Forwarding xDrip+ readings")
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
        unregister()
        BridgeStatus.update { it.copy(running = false) }
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        private const val CHANNEL = "bridge"
        private const val PREFS = "bridge"
        private const val KEY_ENABLED = "enabled"
        const val ACTION_STOP = "com.neruaka.glycoband.STOP"
        const val ACTION_PUBLISH = "com.neruaka.glycoband.PUBLISH"
        private const val EXTRA_SGV = "sgv"
        private const val EXTRA_TREND = "trend"
        private const val EXTRA_TS = "ts"

        fun start(ctx: Context) = ctx.startForegroundService(Intent(ctx, BridgeService::class.java))
        fun stop(ctx: Context) =
            ctx.startService(Intent(ctx, BridgeService::class.java).setAction(ACTION_STOP))

        /** Publishes the given reading once (used by the debug probe button). */
        fun publish(ctx: Context, reading: GlucoseReading) =
            ctx.startForegroundService(
                Intent(ctx, BridgeService::class.java).setAction(ACTION_PUBLISH)
                    .putExtra(EXTRA_SGV, reading.sgv).putExtra(EXTRA_TREND, reading.trend).putExtra(EXTRA_TS, reading.ts)
            )

        fun wasEnabled(ctx: Context) = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getBoolean(KEY_ENABLED, false)
        private fun setEnabled(ctx: Context, v: Boolean) =
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putBoolean(KEY_ENABLED, v).apply()
    }
}
