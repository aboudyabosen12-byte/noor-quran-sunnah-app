package com.abdoehany.noor_islamic_app

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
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
                    "showOverlayNow" -> {
                        val text = call.argument<String>("text")
                            ?: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ"
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(this)) {
                            val intent = Intent(this, DhikrOverlayService::class.java).apply {
                                putExtra(DhikrOverlayService.EXTRA_DHIKR_TEXT, text)
                            }
                            runCatching { startService(intent) }
                            result.success(true)
                        } else {
                            result.success(false)
                        }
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
                        } else {
                            DhikrOverlayAlarmReceiver.cancel(this)
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
