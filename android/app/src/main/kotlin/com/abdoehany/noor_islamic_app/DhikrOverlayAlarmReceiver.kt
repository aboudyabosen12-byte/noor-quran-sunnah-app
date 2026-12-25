package com.abdoehany.noor_islamic_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import java.util.Calendar
import kotlin.random.Random

/**
 * مستقبل التنبيهات الدقيق لإظهار الذكر العائم على شاشة الجوال فوق جميع التطبيقات
 * يستخدم setExactAndAllowWhileIdle + WakeLock قصير لضمان الموثوقية على سامسونج وأندرويد الحديث
 */
class DhikrOverlayAlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val enabled = prefs.getBoolean(KEY_ENABLED, true)
        if (!enabled) return

        val directText = intent.getStringExtra(EXTRA_DIRECT_TEXT)
        val intervalMinutes = prefs.getInt(KEY_INTERVAL, 15).coerceIn(1, 240)
        if (directText == null) {
            scheduleNext(context, intervalMinutes)
        }

        val action = intent.action
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            action == "android.intent.action.QUICKBOOT_POWERON" ||
            action == "com.htc.intent.action.QUICKBOOT_POWERON"
        ) {
            if (prefs.getBoolean(KEY_KEEP_ALIVE, true)) {
                DhikrOverlayKeepAliveService.start(context)
            }
            return
        }

        // احترام ساعات الهدوء الليلية (مع استثناء الاختبار المؤجّل حتى يعمل فوراً في أي وقت)
        if (directText == null && prefs.getBoolean(KEY_QUIET_ENABLED, true)) {
            val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
            val start = prefs.getInt(KEY_QUIET_START, 23)
            val end = prefs.getInt(KEY_QUIET_END, 5)
            val isQuiet = if (start < end) (hour in start until end) else (hour >= start || hour < end)
            if (isQuiet) return
        }

        val dhikr = directText ?: run {
            val pool = getDhikrPool(context)
            pool[Random.nextInt(pool.size)]
        }

        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val wl = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "noor:dhikr_overlay")
        runCatching { wl.acquire(6000L) }

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(context)) {
            launchOverlay(context, dhikr)
        }
    }

    companion object {
        const val PREFS_NAME = "noor_overlay_prefs"
        const val KEY_ENABLED = "enabled"
        const val KEY_KEEP_ALIVE = "keep_alive"
        const val KEY_INTERVAL = "interval"
        const val KEY_QUIET_ENABLED = "quiet_enabled"
        const val KEY_QUIET_START = "quiet_start"
        const val KEY_QUIET_END = "quiet_end"
        const val KEY_DHIKRS = "dhikrs"
        const val EXTRA_DIRECT_TEXT = "extra_direct_text"
        private const val REQUEST_CODE = 7711
        private const val DELAY_TEST_REQUEST_CODE = 7719

        private val defaultDhikrs = listOf(
            "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ",
            "اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ ﷺ",
            "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ",
            "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ",
            "سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَٰهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ"
        )

        fun getDhikrPool(context: Context): List<String> {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val savedSet = prefs.getStringSet(KEY_DHIKRS, null)
            return if (savedSet != null && savedSet.isNotEmpty()) savedSet.toList() else defaultDhikrs
        }

        fun launchOverlay(context: Context, text: String) {
            val serviceIntent = Intent(context, DhikrOverlayService::class.java).apply {
                putExtra(DhikrOverlayService.EXTRA_DHIKR_TEXT, text)
            }
            runCatching { context.startService(serviceIntent) }
        }

        fun scheduleNext(context: Context, intervalMinutes: Int) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = Intent(context, DhikrOverlayAlarmReceiver::class.java)
            val pi = PendingIntent.getBroadcast(
                context,
                REQUEST_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val triggerAt = System.currentTimeMillis() + intervalMinutes.coerceIn(1, 240) * 60_000L
            val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                am.canScheduleExactAlarms()
            } else {
                true
            }
            if (canExact) {
                runCatching {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
                }.onFailure {
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
                }
            } else {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
            }
        }

        fun scheduleDelayedTest(context: Context, seconds: Int, text: String) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = Intent(context, DhikrOverlayAlarmReceiver::class.java).apply {
                putExtra(EXTRA_DIRECT_TEXT, text)
            }
            val pi = PendingIntent.getBroadcast(
                context,
                DELAY_TEST_REQUEST_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val triggerAt = System.currentTimeMillis() + seconds.coerceIn(1, 30) * 1000L
            val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                am.canScheduleExactAlarms()
            } else {
                true
            }
            if (canExact) {
                runCatching {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
                }.onFailure {
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
                }
            } else {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
            }
        }

        fun cancel(context: Context) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = Intent(context, DhikrOverlayAlarmReceiver::class.java)
            val pi = PendingIntent.getBroadcast(
                context,
                REQUEST_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            am.cancel(pi)
        }
    }
}
