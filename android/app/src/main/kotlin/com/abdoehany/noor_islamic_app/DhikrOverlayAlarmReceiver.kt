package com.abdoehany.noor_islamic_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import java.util.Calendar

/**
 * مستقبل التنبيهات الدقيق لإظهار الذكر العائم فوق التطبيقات أو على شاشة القفل
 * يعتمد على DhikrAlertNotifier لمنع التكرار وإيقاظ شاشة القفل بأمان
 */
class DhikrOverlayAlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val directText = intent.getStringExtra(EXTRA_DIRECT_TEXT)
        val forceLockTest = intent.getBooleanExtra(EXTRA_FORCE_LOCK_TEST, false)

        val action = intent.action
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            action == Intent.ACTION_USER_PRESENT ||
            action == ACTION_RESTART_KEEP_ALIVE ||
            action == "android.intent.action.QUICKBOOT_POWERON" ||
            action == "com.htc.intent.action.QUICKBOOT_POWERON"
        ) {
            if (prefs.getBoolean(KEY_ENABLED, true)) {
                val intervalMinutes = prefs.getInt(KEY_INTERVAL, 15).coerceIn(1, 240)
                scheduleNext(context, intervalMinutes)
                if (prefs.getBoolean(KEY_KEEP_ALIVE, true)) {
                    DhikrOverlayKeepAliveService.start(context)
                }
            }
            return
        }

        if (directText == null) {
            val enabled = prefs.getBoolean(KEY_ENABLED, true)
            if (!enabled) return
            val intervalMinutes = prefs.getInt(KEY_INTERVAL, 15).coerceIn(1, 240)
            scheduleNext(context, intervalMinutes)
            if (prefs.getBoolean(KEY_KEEP_ALIVE, true)) {
                DhikrOverlayKeepAliveService.start(context)
            }

            // احترام ساعات الهدوء الليلية للتنبيهات الدورية
            if (prefs.getBoolean(KEY_QUIET_ENABLED, true)) {
                val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
                val start = prefs.getInt(KEY_QUIET_START, 23)
                val end = prefs.getInt(KEY_QUIET_END, 5)
                val isQuiet = if (start < end) (hour in start until end) else (hour >= start || hour < end)
                if (isQuiet) return
            }
        }

        DhikrAlertNotifier.dispatch(
            context = context,
            dhikrText = directText,
            isTest = directText != null,
            forceLockScreen = forceLockTest
        )
    }

    companion object {
        const val PREFS_NAME = DhikrAlertNotifier.PREFS_NAME
        const val KEY_ENABLED = DhikrAlertNotifier.KEY_ENABLED
        const val KEY_KEEP_ALIVE = DhikrAlertNotifier.KEY_KEEP_ALIVE
        const val KEY_INTERVAL = DhikrAlertNotifier.KEY_INTERVAL
        const val KEY_QUIET_ENABLED = DhikrAlertNotifier.KEY_QUIET_ENABLED
        const val KEY_QUIET_START = DhikrAlertNotifier.KEY_QUIET_START
        const val KEY_QUIET_END = DhikrAlertNotifier.KEY_QUIET_END
        const val KEY_DHIKRS = DhikrAlertNotifier.KEY_DHIKRS
        const val EXTRA_DIRECT_TEXT = "extra_direct_text"
        const val EXTRA_FORCE_LOCK_TEST = "extra_force_lock_test"
        const val ACTION_RESTART_KEEP_ALIVE = "com.abdoehany.noor_islamic_app.RESTART_KEEP_ALIVE"
        private const val REQUEST_CODE = 7711
        private const val DELAY_TEST_REQUEST_CODE = 7719
        private const val LOCK_TEST_REQUEST_CODE = 7725
        private const val RESTART_REQUEST_CODE = 7728

        fun scheduleServiceRestart(context: Context, delaySeconds: Int = 5) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = Intent(context, DhikrOverlayAlarmReceiver::class.java).apply {
                action = ACTION_RESTART_KEEP_ALIVE
            }
            val pi = PendingIntent.getBroadcast(
                context,
                RESTART_REQUEST_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val triggerAt = System.currentTimeMillis() + delaySeconds.coerceIn(2, 60) * 1000L
            scheduleAlarmSafe(am, triggerAt, pi)
        }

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
            DhikrAlertNotifier.launchOverlay(context, text, playFeedback = false)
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
            scheduleAlarmSafe(am, triggerAt, pi)
        }

        fun scheduleDelayedTest(
            context: Context,
            seconds: Int,
            text: String,
            forceLockScreen: Boolean = false
        ) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val intent = Intent(context, DhikrOverlayAlarmReceiver::class.java).apply {
                putExtra(EXTRA_DIRECT_TEXT, text)
                putExtra(EXTRA_FORCE_LOCK_TEST, forceLockScreen)
            }
            val pi = PendingIntent.getBroadcast(
                context,
                if (forceLockScreen) LOCK_TEST_REQUEST_CODE else DELAY_TEST_REQUEST_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val triggerAt = System.currentTimeMillis() + seconds.coerceIn(1, 30) * 1000L
            scheduleAlarmSafe(am, triggerAt, pi)
        }

        private fun scheduleAlarmSafe(am: AlarmManager, triggerAt: Long, pi: PendingIntent) {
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
