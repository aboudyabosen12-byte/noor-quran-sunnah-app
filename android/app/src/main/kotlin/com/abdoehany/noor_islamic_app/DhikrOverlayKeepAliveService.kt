package com.abdoehany.noor_islamic_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import java.util.Calendar

/**
 * خدمة خفيفة صامتة في الخلفية تضمن عدم قتل منبّه الذكر العائم أو تنبيه شاشة القفل
 * من قبل سامسونج One UI / شاومي / أندرويد 14-16
 */
class DhikrOverlayKeepAliveService : Service() {

    private val handler = Handler(Looper.getMainLooper())
    private var intervalMinutes: Int = 15

    private val tickRunnable = object : Runnable {
        override fun run() {
            val prefs = getSharedPreferences(DhikrAlertNotifier.PREFS_NAME, Context.MODE_PRIVATE)
            val enabled = prefs.getBoolean(DhikrAlertNotifier.KEY_ENABLED, true)
            val keepAlive = prefs.getBoolean(DhikrAlertNotifier.KEY_KEEP_ALIVE, true)
            if (!enabled || !keepAlive) {
                stopSelf()
                return
            }

            intervalMinutes = prefs.getInt(DhikrAlertNotifier.KEY_INTERVAL, 15).coerceIn(1, 240)
            showDhikrIfAllowed(this@DhikrOverlayKeepAliveService)
            handler.postDelayed(this, intervalMinutes * 60_000L)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val prefs = getSharedPreferences(DhikrAlertNotifier.PREFS_NAME, Context.MODE_PRIVATE)
        val enabled = prefs.getBoolean(DhikrAlertNotifier.KEY_ENABLED, true)
        val keepAlive = prefs.getBoolean(DhikrAlertNotifier.KEY_KEEP_ALIVE, true)

        if (!enabled || !keepAlive || intent?.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }

        intervalMinutes = prefs.getInt(DhikrAlertNotifier.KEY_INTERVAL, 15).coerceIn(1, 240)
        startAsForeground(intervalMinutes)

        handler.removeCallbacks(tickRunnable)
        handler.postDelayed(tickRunnable, intervalMinutes * 60_000L)

        // دعم اختبار مؤجّل لعدة ثوانٍ (فوق التطبيقات أو على شاشة القفل)
        val delaySeconds = intent?.getIntExtra(EXTRA_DELAY_TEST_SECONDS, 0) ?: 0
        val forceLock = intent?.getBooleanExtra(EXTRA_FORCE_LOCK_TEST, false) ?: false
        val testText = intent?.getStringExtra(EXTRA_TEST_TEXT)
        if (delaySeconds > 0) {
            handler.postDelayed({
                DhikrAlertNotifier.dispatch(
                    context = this,
                    dhikrText = testText ?: DhikrAlertNotifier.pickRandomDhikr(this),
                    isTest = true,
                    forceLockScreen = forceLock
                )
            }, delaySeconds * 1000L)
        }

        return START_STICKY
    }

    private fun startAsForeground(intervalMins: Int) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(
                CHANNEL_ID,
                "خدمة الذكر العائم وشاشة القفل",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "إشعار صامت لضمان استمرار ظهور الأذكار فوق التطبيقات وعلى شاشة القفل"
                setShowBadge(false)
                setSound(null, null)
                enableVibration(false)
                lockscreenVisibility = Notification.VISIBILITY_SECRET
            }
            nm.createNotificationChannel(ch)
        }

        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pi = PendingIntent.getActivity(
            this,
            7720,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val intervalText = when (intervalMins) {
            1 -> "كل دقيقة"
            60 -> "كل ساعة"
            120 -> "كل ساعتين"
            else -> "كل $intervalMins دقيقة"
        }

        val notification: Notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_noor)
            .setColor(android.graphics.Color.parseColor("#0E6E54"))
            .setContentTitle("نور القرآن • تذكير الأذكار نشط")
            .setContentText("يظهر ذكر على الشاشة وشاشة القفل $intervalText")
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setVisibility(NotificationCompat.VISIBILITY_SECRET)
            .setOngoing(true)
            .setSilent(true)
            .setContentIntent(pi)
            .build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(NOTIF_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIF_ID, notification)
        }
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        // إعادة جدولة تلقائية سريعة عند إغلاق التطبيق من قائمة التطبيقات الحديثة
        val prefs = getSharedPreferences(DhikrAlertNotifier.PREFS_NAME, Context.MODE_PRIVATE)
        if (prefs.getBoolean(DhikrAlertNotifier.KEY_ENABLED, true)) {
            val intervalMinutes = prefs.getInt(DhikrAlertNotifier.KEY_INTERVAL, 15).coerceIn(1, 240)
            DhikrOverlayAlarmReceiver.scheduleNext(this, intervalMinutes)
            DhikrOverlayAlarmReceiver.scheduleServiceRestart(this, delaySeconds = 5)
        }
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL_ID = "noor_overlay_keepalive_silent"
        private const val NOTIF_ID = 7721
        const val ACTION_STOP = "com.abdoehany.noor_islamic_app.STOP_KEEP_ALIVE"
        const val EXTRA_DELAY_TEST_SECONDS = "delay_test_seconds"
        const val EXTRA_FORCE_LOCK_TEST = "force_lock_test"
        const val EXTRA_TEST_TEXT = "test_text"

        fun showDhikrIfAllowed(context: Context) {
            val prefs = context.getSharedPreferences(DhikrAlertNotifier.PREFS_NAME, Context.MODE_PRIVATE)
            if (prefs.getBoolean(DhikrAlertNotifier.KEY_QUIET_ENABLED, true)) {
                val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
                val start = prefs.getInt(DhikrAlertNotifier.KEY_QUIET_START, 23)
                val end = prefs.getInt(DhikrAlertNotifier.KEY_QUIET_END, 5)
                val isQuiet = if (start < end) (hour in start until end) else (hour >= start || hour < end)
                if (isQuiet) return
            }
            DhikrAlertNotifier.dispatch(context = context, isTest = false, forceLockScreen = false)
        }

        fun start(
            context: Context,
            delayTestSeconds: Int = 0,
            forceLockScreen: Boolean = false,
            testText: String? = null
        ) {
            val intent = Intent(context, DhikrOverlayKeepAliveService::class.java).apply {
                if (delayTestSeconds > 0) {
                    putExtra(EXTRA_DELAY_TEST_SECONDS, delayTestSeconds)
                    putExtra(EXTRA_FORCE_LOCK_TEST, forceLockScreen)
                    if (testText != null) putExtra(EXTRA_TEST_TEXT, testText)
                }
            }
            runCatching {
                ContextCompat.startForegroundService(context, intent)
            }
        }

        fun stop(context: Context) {
            runCatching {
                context.stopService(Intent(context, DhikrOverlayKeepAliveService::class.java))
            }
        }
    }
}
