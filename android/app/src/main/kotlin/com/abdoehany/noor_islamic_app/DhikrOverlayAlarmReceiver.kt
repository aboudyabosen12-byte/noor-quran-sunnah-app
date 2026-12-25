package com.abdoehany.noor_islamic_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import java.util.Calendar
import kotlin.random.Random

/**
 * مستقبل التنبيهات الدورية لإظهار الذكر العائم على شاشة الجوال حتى بعد إغلاق التطبيق
 */
class DhikrOverlayAlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val enabled = prefs.getBoolean(KEY_ENABLED, true)
        if (!enabled) return

        val intervalMinutes = prefs.getInt(KEY_INTERVAL, 15).coerceIn(1, 240)
        // إعادة جدولة التنبيه القادم دائماً
        scheduleNext(context, intervalMinutes)

        if (intent.action == Intent.ACTION_BOOT_COMPLETED) return

        // احترام ساعات الهدوء الليلية
        if (prefs.getBoolean(KEY_QUIET_ENABLED, true)) {
            val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
            val start = prefs.getInt(KEY_QUIET_START, 23)
            val end = prefs.getInt(KEY_QUIET_END, 5)
            val isQuiet = if (start < end) (hour in start until end) else (hour >= start || hour < end)
            if (isQuiet) return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(context)) {
            return
        }

        val savedSet = prefs.getStringSet(KEY_DHIKRS, null)
        val pool = if (savedSet != null && savedSet.isNotEmpty()) {
            savedSet.toList()
        } else {
            defaultDhikrs
        }
        val dhikr = pool[Random.nextInt(pool.size)]

        val serviceIntent = Intent(context, DhikrOverlayService::class.java).apply {
            putExtra(DhikrOverlayService.EXTRA_DHIKR_TEXT, dhikr)
        }
        runCatching { context.startService(serviceIntent) }
    }

    companion object {
        const val PREFS_NAME = "noor_overlay_prefs"
        const val KEY_ENABLED = "enabled"
        const val KEY_INTERVAL = "interval"
        const val KEY_QUIET_ENABLED = "quiet_enabled"
        const val KEY_QUIET_START = "quiet_start"
        const val KEY_QUIET_END = "quiet_end"
        const val KEY_DHIKRS = "dhikrs"
        private const val REQUEST_CODE = 7711

        private val defaultDhikrs = listOf(
            "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ",
            "اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ ﷺ",
            "أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ وَأَتُوبُ إِلَيْهِ",
            "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ الْعَلِيِّ الْعَظِيمِ",
            "سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَٰهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ"
        )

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
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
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
