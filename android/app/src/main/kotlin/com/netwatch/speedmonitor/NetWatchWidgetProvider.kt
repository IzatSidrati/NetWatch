package com.netwatch.speedmonitor

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.os.Build
import android.widget.RemoteViews
import org.json.JSONObject
import java.util.Locale
import kotlin.math.min

/**
 * Native Android 4x2 Home Screen App Widget (Concept D: Split Quota & Speed).
 *
 * Displays real-time Download/Upload speeds on the left and a circular
 * Data Cap usage ring on the right, matching the iOS Home Screen widget design.
 */
class NetWatchWidgetProvider : AppWidgetProvider() {

    companion object {
        private const val FLUTTER_PREFS = "FlutterSharedPreferences"
        private const val KEY_DATA_CAP = "flutter.netwatch_data_cap_config"
        private const val KEY_SPEED_UNIT = "flutter.netwatch_speed_unit"

        @Volatile
        private var cachedUsedBytes: Long = 0L

        @Volatile
        private var lastQuotaQueryMs: Long = 0L

        fun updateAllWidgets(
            context: Context,
            rxBps: Double,
            txBps: Double,
            unit: String? = null
        ) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, NetWatchWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            if (ids.isEmpty()) return

            val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
            val activeUnit = unit ?: prefs.getString(KEY_SPEED_UNIT, "bits") ?: "bits"
            val limitBytes = readDataCapLimitBytes(prefs)

            // Refresh NetworkStatsManager total at most once per 60 seconds to save battery.
            val now = System.currentTimeMillis()
            if (now - lastQuotaQueryMs > 60_000L) {
                lastQuotaQueryMs = now
                val helper = DataUsageHelper(context)
                if (helper.hasUsageStatsPermission()) {
                    val daily = helper.getDailyDataUsage(days = 7)
                    cachedUsedBytes = daily.sumOf {
                        (it["mobileBytes"] as? Long ?: 0L) + (it["wifiBytes"] as? Long ?: 0L)
                    }
                }
            }

            val views = buildRemoteViews(
                context = context,
                rxBps = rxBps,
                txBps = txBps,
                unit = activeUnit,
                usedBytes = cachedUsedBytes,
                limitBytes = limitBytes
            )

            for (id in ids) {
                manager.updateAppWidget(id, views)
            }
        }

        private fun buildRemoteViews(
            context: Context,
            rxBps: Double,
            txBps: Double,
            unit: String,
            usedBytes: Long,
            limitBytes: Long
        ): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_netwatch_split)

            views.setTextViewText(R.id.widget_network_badge, activeNetworkLabel(context))
            views.setTextViewText(R.id.widget_download_speed, formatSpeed(rxBps, unit))
            views.setTextViewText(R.id.widget_upload_speed, formatSpeed(txBps, unit))

            val ratio = if (limitBytes > 0L) {
                (usedBytes.toDouble() / limitBytes.toDouble()).coerceIn(0.0, 1.0)
            } else {
                0.0
            }

            val ringBitmap = renderCapRingBitmap(ratio)
            views.setImageViewBitmap(R.id.widget_cap_ring, ringBitmap)
            views.setTextViewText(
                R.id.widget_cap_label,
                "${formatBytes(usedBytes)} / ${formatBytes(limitBytes)}"
            )

            // Tap anywhere on widget to open NetWatch app.
            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
                ?: Intent(context, MainActivity::class.java)
            launchIntent.flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            val pendingIntent = PendingIntent.getActivity(
                context,
                2001,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            return views
        }

        private fun renderCapRingBitmap(ratio: Double): Bitmap {
            val size = 220
            val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bitmap)
            val center = size / 2f
            val stroke = 18f
            val radius = (min(size, size) / 2f) - stroke

            val trackPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.argb(32, 255, 255, 255)
                style = Paint.Style.STROKE
                strokeWidth = stroke
            }
            canvas.drawCircle(center, center, radius, trackPaint)

            val ringColor = when {
                ratio >= 0.90 -> Color.parseColor("#EF4444")
                ratio >= 0.75 -> Color.parseColor("#F59E0B")
                else -> Color.parseColor("#00E5FF")
            }

            if (ratio > 0.0) {
                val activePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = ringColor
                    style = Paint.Style.STROKE
                    strokeWidth = stroke
                    strokeCap = Paint.Cap.ROUND
                }
                val oval = RectF(
                    center - radius,
                    center - radius,
                    center + radius,
                    center + radius
                )
                canvas.drawArc(oval, -90f, (360.0 * ratio).toFloat(), false, activePaint)
            }

            val pctText = "${(ratio * 100).toInt()}%"
            val pctPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.WHITE
                textAlign = Paint.Align.CENTER
                typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
                textSize = 44f
            }
            val subPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.argb(150, 255, 255, 255)
                textAlign = Paint.Align.CENTER
                textSize = 26f
            }

            canvas.drawText(pctText, center, center + 6f, pctPaint)
            canvas.drawText("Cap", center, center + 38f, subPaint)

            return bitmap
        }

        private fun readDataCapLimitBytes(prefs: android.content.SharedPreferences): Long {
            val defaultLimit = 10L * 1024L * 1024L * 1024L // 10 GB
            val jsonStr = prefs.getString(KEY_DATA_CAP, null) ?: return defaultLimit
            return try {
                val obj = JSONObject(jsonStr)
                val limitMb = obj.optDouble("limitMb", 10240.0)
                (limitMb * 1024.0 * 1024.0).toLong()
            } catch (_: Exception) {
                defaultLimit
            }
        }

        private fun activeNetworkLabel(context: Context): String {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val caps = cm.getNetworkCapabilities(cm.activeNetwork) ?: return "Offline"
                return when {
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "Wi-Fi"
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "Mobile"
                    caps.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "Ethernet"
                    else -> "Online"
                }
            }
            return "Online"
        }

        private fun formatSpeed(bytesPerSec: Double, unit: String): String {
            val safe = if (bytesPerSec.isFinite() && bytesPerSec > 0) bytesPerSec else 0.0
            return if (unit == "bytes") {
                if (safe >= 1024 * 1024) {
                    String.format(Locale.US, "%.2f MB/s", safe / (1024.0 * 1024.0))
                } else {
                    String.format(Locale.US, "%.1f KB/s", safe / 1024.0)
                }
            } else {
                val bits = safe * 8.0
                if (bits >= 1_000_000) {
                    String.format(Locale.US, "%.2f Mbps", bits / 1_000_000.0)
                } else {
                    String.format(Locale.US, "%.1f Kbps", bits / 1_000.0)
                }
            }
        }

        private fun formatBytes(bytes: Long): String {
            if (bytes <= 0L) return "0 B"
            val kb = 1024.0
            val mb = kb * 1024.0
            val gb = mb * 1024.0
            return when {
                bytes >= gb -> String.format(Locale.US, "%.1f GB", bytes / gb)
                bytes >= mb -> String.format(Locale.US, "%.0f MB", bytes / mb)
                bytes >= kb -> String.format(Locale.US, "%.0f KB", bytes / kb)
                else -> "$bytes B"
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        updateAllWidgets(context, 0.0, 0.0)
    }
}
