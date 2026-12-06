package com.netwatch.speedmonitor

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.net.TrafficStats
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.core.graphics.drawable.IconCompat
import java.util.Locale
import kotlin.math.max

/**
 * Foreground Service that measures real-time Download & Upload throughput every
 * 1 second via [TrafficStats] and renders the live speed value directly in the
 * Android Status Bar using [IconCompat.createWithBitmap].
 */
class NetSpeedService : Service() {

    companion object {
        const val CHANNEL_ID = "netwatch_live_speed_channel"
        const val NOTIFICATION_ID = 1001

        const val EXTRA_UNIT = "speed_unit"
        const val ACTION_UPDATE_UNIT = "com.netwatch.speedmonitor.UPDATE_UNIT"

        @Volatile
        var isRunning: Boolean = false
            private set

        @Volatile
        var currentUnit: String = "bits" // "bytes" or "bits"

        /**
         * Listener invoked every second on the main thread so [MainActivity]
         * can forward live samples to Flutter's EventChannel.
         */
        @Volatile
        var onTrafficUpdate: ((rxBps: Double, txBps: Double) -> Unit)? = null
    }

    private val handler = Handler(Looper.getMainLooper())
    private var lastRxBytes: Long = 0L
    private var lastTxBytes: Long = 0L
    private var lastTimestampMs: Long = 0L

    private val tickerRunnable = object : Runnable {
        override fun run() {
            if (!isRunning) return
            sampleTrafficAndUpdate()
            handler.postDelayed(this, 1000L)
        }
    }

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        intent?.getStringExtra(EXTRA_UNIT)?.let { unit ->
            currentUnit = unit
        }

        if (intent?.action == ACTION_UPDATE_UNIT) {
            return START_STICKY
        }

        if (!isRunning) {
            isRunning = true
            lastRxBytes = max(TrafficStats.getTotalRxBytes(), 0L)
            lastTxBytes = max(TrafficStats.getTotalTxBytes(), 0L)
            lastTimestampMs = System.currentTimeMillis()

            val initialNotification = buildNotification(0.0, 0.0)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    initialNotification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
                )
            } else {
                startForeground(NOTIFICATION_ID, initialNotification)
            }

            handler.removeCallbacks(tickerRunnable)
            handler.postDelayed(tickerRunnable, 1000L)
        }

        return START_STICKY
    }

    override fun onDestroy() {
        isRunning = false
        handler.removeCallbacks(tickerRunnable)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun sampleTrafficAndUpdate() {
        val now = System.currentTimeMillis()
        val currentRx = max(TrafficStats.getTotalRxBytes(), 0L)
        val currentTx = max(TrafficStats.getTotalTxBytes(), 0L)

        val elapsedSec = max((now - lastTimestampMs) / 1000.0, 0.5)
        val rxDelta = max(currentRx - lastRxBytes, 0L)
        val txDelta = max(currentTx - lastTxBytes, 0L)

        lastRxBytes = currentRx
        lastTxBytes = currentTx
        lastTimestampMs = now

        val rxBps = rxDelta / elapsedSec
        val txBps = txDelta / elapsedSec

        onTrafficUpdate?.invoke(rxBps, txBps)
        NetWatchWidgetProvider.updateAllWidgets(this, rxBps, txBps, currentUnit)

        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(NOTIFICATION_ID, buildNotification(rxBps, txBps))
    }

    private fun buildNotification(rxBps: Double, txBps: Double): Notification {
        val totalBps = rxBps + txBps
        val (valueText, unitText) = formatForStatusBar(totalBps, currentUnit)
        val iconBitmap = renderSpeedIconBitmap(valueText, unitText)

        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val downFormatted = formatReadable(rxBps, currentUnit)
        val upFormatted = formatReadable(txBps, currentUnit)

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(IconCompat.createWithBitmap(iconBitmap))
            .setContentTitle("NetWatch · $valueText $unitText")
            .setContentText("↓ $downFormatted   ↑ $upFormatted")
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setContentIntent(pendingIntent)
            .build()
    }

    /**
     * Renders a crisp 96x96 monochrome bitmap with the live speed number on top
     * and the unit label (KB/s, MB/s, Kbps, Mbps) underneath for the Status Bar.
     */
    private fun renderSpeedIconBitmap(value: String, unit: String): Bitmap {
        val size = 96
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val valuePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            textSize = if (value.length >= 4) 38f else 48f
        }

        val unitPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            textSize = 24f
        }

        val centerX = size / 2f
        canvas.drawText(value, centerX, 50f, valuePaint)
        canvas.drawText(unit, centerX, 82f, unitPaint)

        return bitmap
    }

    private fun formatForStatusBar(bytesPerSec: Double, unit: String): Pair<String, String> {
        return if (unit == "bytes") {
            if (bytesPerSec >= 1024 * 1024) {
                val mb = bytesPerSec / (1024.0 * 1024.0)
                val v = if (mb >= 10) String.format(Locale.US, "%.0f", mb)
                else String.format(Locale.US, "%.1f", mb)
                v to "MB/s"
            } else {
                val kb = bytesPerSec / 1024.0
                val v = String.format(Locale.US, "%.0f", kb)
                v to "KB/s"
            }
        } else {
            val bits = bytesPerSec * 8.0
            if (bits >= 1_000_000) {
                val mbps = bits / 1_000_000.0
                val v = if (mbps >= 10) String.format(Locale.US, "%.0f", mbps)
                else String.format(Locale.US, "%.1f", mbps)
                v to "Mbps"
            } else {
                val kbps = bits / 1_000.0
                val v = String.format(Locale.US, "%.0f", kbps)
                v to "Kbps"
            }
        }
    }

    private fun formatReadable(bytesPerSec: Double, unit: String): String {
        val (v, u) = formatForStatusBar(bytesPerSec, unit)
        return "$v $u"
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Live Network Speed",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows real-time download and upload speed in the status bar."
                setShowBadge(false)
                enableLights(false)
                enableVibration(false)
            }
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.createNotificationChannel(channel)
        }
    }
}
