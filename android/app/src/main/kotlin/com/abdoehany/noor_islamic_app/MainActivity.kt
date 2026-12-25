package com.abdoehany.noor_islamic_app

import android.app.AlarmManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.abdoehany.noor_islamic_app/overlay"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canDrawOverlays" -> {
                        val allowed = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            Settings.canDrawOverlays(this)
                        } else {
                            true
                        }
                        result.success(allowed)
                    }
                    "requestOverlayPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")
                            ).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            runCatching { startActivity(intent) }
                        }
                        result.success(true)
                    }
                    "isIgnoringBatteryOptimizations" -> {
                        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                        val ok = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            pm.isIgnoringBatteryOptimizations(packageName)
                        } else {
                            true
                        }
                        result.success(ok)
                    }
                    "requestIgnoreBatteryOptimizations" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val intent = Intent(
                                Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                                Uri.parse("package:$packageName")
                            ).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            runCatching { startActivity(intent) }.onFailure {
                                runCatching {
                                    startActivity(
                                        Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
                                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                        }
                                    )
                                }
                            }
                        }
                        result.success(true)
                    }
                    "canScheduleExactAlarms" -> {
                        val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
                        val ok = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            am.canScheduleExactAlarms()
                        } else {
                            true
                        }
                        result.success(ok)
                    }
                    "requestExactAlarmPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            val intent = Intent(
                                Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                                Uri.parse("package:$packageName")
                            ).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            runCatching { startActivity(intent) }
                        }
                        result.success(true)
                    }
                    "showOverlayNow" -> {
                        val text = call.argument<String>("text")
                            ?: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ"
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(this)) {
                            DhikrOverlayAlarmReceiver.launchOverlay(this, text)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                    "showOverlayDelayed" -> {
                        val seconds = call.argument<Int>("seconds") ?: 3
                        val text = call.argument<String>("text")
                            ?: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ"
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(this)) {
                            DhikrOverlayAlarmReceiver.scheduleDelayedTest(this, seconds, text)
                            val prefs = getSharedPreferences(DhikrOverlayAlarmReceiver.PREFS_NAME, Context.MODE_PRIVATE)
                            if (prefs.getBoolean(DhikrOverlayAlarmReceiver.KEY_KEEP_ALIVE, true)) {
                                DhikrOverlayKeepAliveService.start(this, delayTestSeconds = seconds)
                            }
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                    "setKeepAliveEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        val prefs = getSharedPreferences(DhikrOverlayAlarmReceiver.PREFS_NAME, Context.MODE_PRIVATE)
                        prefs.edit().putBoolean(DhikrOverlayAlarmReceiver.KEY_KEEP_ALIVE, enabled).apply()
                        val masterEnabled = prefs.getBoolean(DhikrOverlayAlarmReceiver.KEY_ENABLED, true)
                        if (enabled && masterEnabled) {
                            DhikrOverlayKeepAliveService.start(this)
                        } else {
                            DhikrOverlayKeepAliveService.stop(this)
                        }
                        result.success(true)
                    }
                    "isKeepAliveEnabled" -> {
                        val prefs = getSharedPreferences(DhikrOverlayAlarmReceiver.PREFS_NAME, Context.MODE_PRIVATE)
                        result.success(prefs.getBoolean(DhikrOverlayAlarmReceiver.KEY_KEEP_ALIVE, true))
                    }
                    "scheduleOverlayAlerts" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        val interval = call.argument<Int>("intervalMinutes") ?: 15
                        val quietEnabled = call.argument<Boolean>("quietEnabled") ?: true
                        val quietStart = call.argument<Int>("quietStart") ?: 23
                        val quietEnd = call.argument<Int>("quietEnd") ?: 5
                        val dhikrs = call.argument<List<String>>("dhikrs") ?: emptyList()

                        val prefs = getSharedPreferences(
                            DhikrOverlayAlarmReceiver.PREFS_NAME,
                            Context.MODE_PRIVATE
                        )
                        val keepAlive = prefs.getBoolean(DhikrOverlayAlarmReceiver.KEY_KEEP_ALIVE, true)
                        prefs.edit()
                            .putBoolean(DhikrOverlayAlarmReceiver.KEY_ENABLED, enabled)
                            .putInt(DhikrOverlayAlarmReceiver.KEY_INTERVAL, interval)
                            .putBoolean(DhikrOverlayAlarmReceiver.KEY_QUIET_ENABLED, quietEnabled)
                            .putInt(DhikrOverlayAlarmReceiver.KEY_QUIET_START, quietStart)
                            .putInt(DhikrOverlayAlarmReceiver.KEY_QUIET_END, quietEnd)
                            .putStringSet(DhikrOverlayAlarmReceiver.KEY_DHIKRS, dhikrs.toSet())
                            .apply()

                        if (enabled) {
                            DhikrOverlayAlarmReceiver.scheduleNext(this, interval)
                            if (keepAlive && (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(this))) {
                                DhikrOverlayKeepAliveService.start(this)
                            }
                        } else {
                            DhikrOverlayAlarmReceiver.cancel(this)
                            DhikrOverlayKeepAliveService.stop(this)
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
