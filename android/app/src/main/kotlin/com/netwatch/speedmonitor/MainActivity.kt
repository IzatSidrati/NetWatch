package com.netwatch.speedmonitor

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.TrafficStats
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import kotlin.math.max

class MainActivity : FlutterActivity() {

    companion object {
        private const val METHOD_CHANNEL = "com.netwatch.speedmonitor/traffic"
        private const val EVENT_CHANNEL = "com.netwatch.speedmonitor/traffic_stream"
        private const val REQ_POST_NOTIFICATIONS = 4001
    }

    private lateinit var dataUsageHelper: DataUsageHelper
    private val ioExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    private var eventSink: EventChannel.EventSink? = null
    private var localPollRunnable: Runnable? = null
    private var lastRx: Long = 0L
    private var lastTx: Long = 0L
    private var lastTs: Long = 0L

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        dataUsageHelper = DataUsageHelper(this)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startService" -> {
                        val unit = call.argument<String>("unit") ?: "bits"
                        val intent = Intent(this, NetSpeedService::class.java).apply {
                            putExtra(NetSpeedService.EXTRA_UNIT, unit)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(true)
                    }

                    "stopService" -> {
                        stopService(Intent(this, NetSpeedService::class.java))
                        result.success(true)
                    }

                    "isServiceRunning" -> {
                        result.success(NetSpeedService.isRunning)
                    }

                    "setSpeedUnit" -> {
                        val unit = call.argument<String>("unit") ?: "bits"
                        NetSpeedService.currentUnit = unit
                        if (NetSpeedService.isRunning) {
                            val intent = Intent(this, NetSpeedService::class.java).apply {
                                action = NetSpeedService.ACTION_UPDATE_UNIT
                                putExtra(NetSpeedService.EXTRA_UNIT, unit)
                            }
                            startService(intent)
                        }
                        result.success(null)
                    }

                    "hasUsageStatsPermission" -> {
                        result.success(dataUsageHelper.hasUsageStatsPermission())
                    }

                    "openUsageStatsSettings" -> {
                        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(null)
                    }

                    "hasNotificationPermission" -> {
                        result.success(hasNotificationPermission())
                    }

                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                            !hasNotificationPermission()
                        ) {
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                REQ_POST_NOTIFICATIONS
                            )
                        }
                        result.success(hasNotificationPermission())
                    }

                    "getDailyDataUsage" -> {
                        val days = call.argument<Int>("days") ?: 7
                        ioExecutor.execute {
                            val data = dataUsageHelper.getDailyDataUsage(days)
                            mainHandler.post { result.success(data) }
                        }
                    }

                    "getAppDataUsage" -> {
                        val days = call.argument<Int>("days") ?: 7
                        ioExecutor.execute {
                            val data = dataUsageHelper.getAppDataUsage(days)
                            mainHandler.post { result.success(data) }
                        }
                    }

                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    startTrafficStream()
                }

                override fun onCancel(arguments: Any?) {
                    stopTrafficStream()
                    eventSink = null
                }
            })
    }

    private fun startTrafficStream() {
        NetSpeedService.onTrafficUpdate = { rxBps, txBps ->
            eventSink?.success(
                mapOf(
                    "downloadBytesPerSec" to rxBps,
                    "uploadBytesPerSec" to txBps
                )
            )
        }

        // Also poll TrafficStats directly while the app is foregrounded even if
        // the user has disabled the persistent status bar service.
        lastRx = max(TrafficStats.getTotalRxBytes(), 0L)
        lastTx = max(TrafficStats.getTotalTxBytes(), 0L)
        lastTs = System.currentTimeMillis()

        val runnable = object : Runnable {
            override fun run() {
                if (!NetSpeedService.isRunning) {
                    val now = System.currentTimeMillis()
                    val rx = max(TrafficStats.getTotalRxBytes(), 0L)
                    val tx = max(TrafficStats.getTotalTxBytes(), 0L)
                    val sec = max((now - lastTs) / 1000.0, 0.5)
                    val rxBps = max(rx - lastRx, 0L) / sec
                    val txBps = max(tx - lastTx, 0L) / sec
                    lastRx = rx
                    lastTx = tx
                    lastTs = now

                    eventSink?.success(
                        mapOf(
                            "downloadBytesPerSec" to rxBps,
                            "uploadBytesPerSec" to txBps
                        )
                    )
                }
                mainHandler.postDelayed(this, 1000L)
            }
        }
        localPollRunnable = runnable
        mainHandler.postDelayed(runnable, 1000L)
    }

    private fun stopTrafficStream() {
        NetSpeedService.onTrafficUpdate = null
        localPollRunnable?.let { mainHandler.removeCallbacks(it) }
        localPollRunnable = null
    }

    private fun hasNotificationPermission(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    override fun onDestroy() {
        stopTrafficStream()
        ioExecutor.shutdown()
        super.onDestroy()
    }
}
