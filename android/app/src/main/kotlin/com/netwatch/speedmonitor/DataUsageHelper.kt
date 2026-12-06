package com.netwatch.speedmonitor

import android.app.AppOpsManager
import android.app.usage.NetworkStats
import android.app.usage.NetworkStatsManager
import android.content.Context
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.os.Build
import android.os.Process
import java.util.Calendar

/**
 * Helper class encapsulating Android [NetworkStatsManager] queries for:
 *  - 7-day daily Mobile vs Wi-Fi usage buckets
 *  - Per-application Mobile vs Wi-Fi usage sorted descending by total bytes
 */
class DataUsageHelper(private val context: Context) {

    fun hasUsageStatsPermission(): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun getDailyDataUsage(days: Int = 7): List<Map<String, Any>> {
        if (!hasUsageStatsPermission()) return emptyList()

        val statsManager =
            context.getSystemService(Context.NETWORK_STATS_SERVICE) as NetworkStatsManager
        val results = mutableListOf<Map<String, Any>>()

        val cal = Calendar.getInstance()
        cal.set(Calendar.HOUR_OF_DAY, 0)
        cal.set(Calendar.MINUTE, 0)
        cal.set(Calendar.SECOND, 0)
        cal.set(Calendar.MILLISECOND, 0)

        for (offset in (days - 1) downTo 0) {
            val dayStart = (cal.clone() as Calendar).apply {
                add(Calendar.DAY_OF_YEAR, -offset)
            }
            val dayEnd = (dayStart.clone() as Calendar).apply {
                add(Calendar.DAY_OF_YEAR, 1)
            }

            val startMs = dayStart.timeInMillis
            val endMs = minOf(dayEnd.timeInMillis, System.currentTimeMillis())

            val mobileBytes = queryDeviceSummary(
                statsManager,
                ConnectivityManager.TYPE_MOBILE,
                startMs,
                endMs
            )
            val wifiBytes = queryDeviceSummary(
                statsManager,
                ConnectivityManager.TYPE_WIFI,
                startMs,
                endMs
            )

            results.add(
                mapOf(
                    "timestamp" to startMs,
                    "mobileBytes" to mobileBytes,
                    "wifiBytes" to wifiBytes
                )
            )
        }

        return results
    }

    fun getAppDataUsage(days: Int = 7): List<Map<String, Any>> {
        if (!hasUsageStatsPermission()) return emptyList()

        val statsManager =
            context.getSystemService(Context.NETWORK_STATS_SERVICE) as NetworkStatsManager
        val pm = context.packageManager

        val endMs = System.currentTimeMillis()
        val startMs = endMs - (days.toLong() * 24L * 60L * 60L * 1000L)

        val mobileByUid = queryByUid(statsManager, ConnectivityManager.TYPE_MOBILE, startMs, endMs)
        val wifiByUid = queryByUid(statsManager, ConnectivityManager.TYPE_WIFI, startMs, endMs)

        val allUids = (mobileByUid.keys + wifiByUid.keys).toSet()
        val entries = mutableListOf<Map<String, Any>>()

        for (uid in allUids) {
            val mobile = mobileByUid[uid] ?: 0L
            val wifi = wifiByUid[uid] ?: 0L
            val total = mobile + wifi
            if (total <= 0L) continue

            val packages = pm.getPackagesForUid(uid)
            val pkgName = packages?.firstOrNull() ?: "uid.$uid"
            val appName = try {
                if (packages != null && packages.isNotEmpty()) {
                    val info = pm.getApplicationInfo(pkgName, 0)
                    pm.getApplicationLabel(info).toString()
                } else {
                    "System ($uid)"
                }
            } catch (_: PackageManager.NameNotFoundException) {
                pkgName
            }

            entries.add(
                mapOf(
                    "uid" to uid,
                    "packageName" to pkgName,
                    "appName" to appName,
                    "mobileBytes" to mobile,
                    "wifiBytes" to wifi
                )
            )
        }

        return entries.sortedByDescending {
            ((it["mobileBytes"] as Long) + (it["wifiBytes"] as Long))
        }.take(30)
    }

    private fun queryDeviceSummary(
        statsManager: NetworkStatsManager,
        networkType: Int,
        startMs: Long,
        endMs: Long
    ): Long {
        if (endMs <= startMs) return 0L
        return try {
            val bucket = statsManager.querySummaryForDevice(networkType, null, startMs, endMs)
            bucket.rxBytes + bucket.txBytes
        } catch (_: Exception) {
            0L
        }
    }

    private fun queryByUid(
        statsManager: NetworkStatsManager,
        networkType: Int,
        startMs: Long,
        endMs: Long
    ): Map<Int, Long> {
        val totals = HashMap<Int, Long>()
        try {
            val networkStats = statsManager.querySummary(networkType, null, startMs, endMs)
            val bucket = NetworkStats.Bucket()
            while (networkStats.hasNextBucket()) {
                networkStats.getNextBucket(bucket)
                val uid = bucket.uid
                val bytes = bucket.rxBytes + bucket.txBytes
                totals[uid] = (totals[uid] ?: 0L) + bytes
            }
            networkStats.close()
        } catch (_: Exception) {
            // Gracefully return partial/empty map on restricted devices.
        }
        return totals
    }
}
