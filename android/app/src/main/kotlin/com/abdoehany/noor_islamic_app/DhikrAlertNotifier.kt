package com.abdoehany.noor_islamic_app

import android.app.KeyguardManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import kotlin.math.max
import kotlin.random.Random

/**
 * المنسّق المركزي لإشعارات وتنبيهات الذكر في التطبيق (الإصدار 6.1):
 * - إذا كان الهاتف مقفولاً أو الشاشة مطفأة: يوقظ الشاشة ويعرض بطاقة الذكر الفاخرة على شاشة القفل
 *   عبر fullScreenIntent + DhikrLockScreenActivity (مع إشعار عام مرئي على شاشة القفل كطبقة ثانية)
 * - إذا كان الهاتف مفتوحاً: يعرض بطاقة الذكر العائمة فوق التطبيقات (DhikrOverlayService)
 *   مع ارتداد آمن لإشعار عام عالي الأولوية إذا رفض أندرويد 12+ تشغيل الخدمة من الخلفية
 * - يمنع التكرار بين المنبّه الدقيق والخدمة الصامتة واختبارات التأجيل عبر طوابع زمنية مشتركة
 */
object DhikrAlertNotifier {

    const val PREFS_NAME = "noor_overlay_prefs"
    const val KEY_ENABLED = "enabled"
    const val KEY_KEEP_ALIVE = "keep_alive"
    const val KEY_LOCK_SCREEN_ENABLED = "lock_screen_enabled"
    const val KEY_INTERVAL = "interval"
    const val KEY_QUIET_ENABLED = "quiet_enabled"
    const val KEY_QUIET_START = "quiet_start"
    const val KEY_QUIET_END = "quiet_end"
    const val KEY_SOUND = "sound_enabled"
    const val KEY_VIBRATE = "vibrate_enabled"
    const val KEY_DHIKRS = "dhikrs"
    const val KEY_LAST_SHOWN_MS = "last_shown_ms"
    const val KEY_LAST_TEST_MS = "last_test_ms"

    private const val CHANNEL_PREFIX = "noor_dhikr_alert_"
    private const val LOCK_NOTIF_ID = 7730

    fun areNotificationsEnabled(context: Context): Boolean {
        return runCatching {
            NotificationManagerCompat.from(context).areNotificationsEnabled()
        }.getOrDefault(true)
    }

    fun isScreenLockedOrOff(context: Context): Boolean {
        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val km = context.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        val screenOff = !pm.isInteractive
        val locked = km.isKeyguardLocked
        return screenOff || locked
    }

    fun canUseFullScreenIntent(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            return nm.canUseFullScreenIntent()
        }
        return true
    }

    private fun channelIdFor(sound: Boolean, vibrate: Boolean): String =
        "${CHANNEL_PREFIX}${if (sound) "s" else "n"}${if (vibrate) "v" else "n"}"

    private fun ensureChannel(context: Context, sound: Boolean, vibrate: Boolean): String {
        val channelId = channelIdFor(sound, vibrate)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(channelId) == null) {
                val label = when {
                    sound && vibrate -> "تنبيهات الأذكار (صوت + اهتزاز + شاشة القفل)"
                    sound -> "تنبيهات الأذكار (صوت + شاشة القفل)"
                    vibrate -> "تنبيهات الأذكار (اهتزاز + شاشة القفل)"
                    else -> "تنبيهات الأذكار (صامتة على الشاشة)"
                }
                val ch = NotificationChannel(
                    channelId,
                    label,
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "تنبيهات دورية لإظهار الأذكار على شاشة القفل وفوق التطبيقات"
                    lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
                    enableVibration(vibrate)
                    setBypassDnd(false)
                    if (vibrate) {
                        vibrationPattern = longArrayOf(0, 180, 110, 180)
                    }
                    if (sound) {
                        val soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                        setSound(
                            soundUri,
                            AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                .build()
                        )
                    } else {
                        setSound(null, null)
                    }
                }
                nm.createNotificationChannel(ch)
            }
        }
        return channelId
    }

    fun playSoftFeedback(context: Context, sound: Boolean, vibrate: Boolean) {
        if (vibrate) {
            runCatching {
                val pattern = longArrayOf(0, 150, 90, 150)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                    vm.defaultVibrator.vibrate(VibrationEffect.createWaveform(pattern, -1))
                } else {
                    @Suppress("DEPRECATION")
                    val vibrator = context.getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        vibrator.vibrate(VibrationEffect.createWaveform(pattern, -1))
                    } else {
                        @Suppress("DEPRECATION")
                        vibrator.vibrate(pattern, -1)
                    }
                }
            }
        }
        if (sound) {
            runCatching {
                val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                val ringtone = RingtoneManager.getRingtone(context, uri)
                ringtone?.play()
            }
        }
    }

    fun pickRandomDhikr(context: Context): String {
        val pool = DhikrOverlayAlarmReceiver.getDhikrPool(context)
        return pool[Random.nextInt(pool.size)]
    }

    /**
     * إرسال تنبيه الذكر بالطريقة الأنسب حسب حالة الهاتف (مقفول أم مفتوح)
     * @param isTest إذا كان true يتجاوز ساعات الهدوء، مع منع التكرار خلال 3.5 ثانية
     * @param forceLockScreen إذا كان true يعرض بطاقة شاشة القفل حتى لو كانت الشاشة مفتوحة
     */
    fun dispatch(
        context: Context,
        dhikrText: String? = null,
        isTest: Boolean = false,
        forceLockScreen: Boolean = false
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val now = System.currentTimeMillis()
        if (isTest) {
            val lastTest = prefs.getLong(KEY_LAST_TEST_MS, 0L)
            if (lastTest > 0L && now - lastTest < 3_500L) {
                return
            }
            prefs.edit().putLong(KEY_LAST_TEST_MS, now).apply()
        } else {
            if (!prefs.getBoolean(KEY_ENABLED, true)) return
            val intervalMinutes = prefs.getInt(KEY_INTERVAL, 15).coerceIn(1, 240)
            val lastShown = prefs.getLong(KEY_LAST_SHOWN_MS, 0L)
            val cooldownMs = max(25_000L, (intervalMinutes * 60_000L * 0.65).toLong())
            if (lastShown > 0L && now - lastShown < cooldownMs) {
                return
            }
        }

        val text = dhikrText ?: pickRandomDhikr(context)
        val sound = prefs.getBoolean(KEY_SOUND, true)
        val vibrate = prefs.getBoolean(KEY_VIBRATE, true)
        val lockEnabled = prefs.getBoolean(KEY_LOCK_SCREEN_ENABLED, true)

        prefs.edit().putLong(KEY_LAST_SHOWN_MS, now).apply()

        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        @Suppress("DEPRECATION")
        val wakeLock = pm.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK or
                if (forceLockScreen || isScreenLockedOrOff(context)) PowerManager.ACQUIRE_CAUSES_WAKEUP or PowerManager.SCREEN_DIM_WAKE_LOCK else 0,
            "noor:dhikr_alert"
        )
        runCatching { wakeLock.acquire(8_000L) }

        val shouldShowLockCard = forceLockScreen || (lockEnabled && isScreenLockedOrOff(context))

        if (shouldShowLockCard) {
            showOnLockScreen(context, text, sound, vibrate)
        } else {
            val canOverlay = Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(context)
            if (canOverlay) {
                val started = launchOverlay(context, text, playFeedback = true)
                // ارتداد مضمون إلى إشعار عالي الأولوية إذا رفض أندرويد تشغيل الخدمة من الخلفية
                if (!started) {
                    postPublicNotification(context, text, sound, vibrate, withFullScreenIntent = false)
                }
            } else {
                postPublicNotification(context, text, sound, vibrate, withFullScreenIntent = false)
            }
        }
    }

    fun showOnLockScreen(
        context: Context,
        dhikrText: String,
        sound: Boolean,
        vibrate: Boolean
    ) {
        postPublicNotification(context, dhikrText, sound, vibrate, withFullScreenIntent = true)

        val canOverlay = Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(context)
        if (canOverlay || canUseFullScreenIntent(context)) {
            val lockIntent = Intent(context, DhikrLockScreenActivity::class.java).apply {
                putExtra(DhikrLockScreenActivity.EXTRA_DHIKR_TEXT, dhikrText)
                putExtra(DhikrLockScreenActivity.EXTRA_PLAY_FEEDBACK, !areNotificationsEnabled(context))
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_NO_USER_ACTION
                )
            }
            runCatching { context.startActivity(lockIntent) }
        }
    }

    fun launchOverlay(context: Context, text: String, playFeedback: Boolean = false): Boolean {
        val serviceIntent = Intent(context, DhikrOverlayService::class.java).apply {
            putExtra(DhikrOverlayService.EXTRA_DHIKR_TEXT, text)
            putExtra(DhikrOverlayService.EXTRA_PLAY_FEEDBACK, playFeedback)
        }
        return runCatching {
            context.startService(serviceIntent) != null
        }.getOrDefault(false)
    }

    fun postPublicNotification(
        context: Context,
        dhikrText: String,
        sound: Boolean,
        vibrate: Boolean,
        withFullScreenIntent: Boolean
    ) {
        val channelId = ensureChannel(context, sound, vibrate)
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        val lockIntent = Intent(context, DhikrLockScreenActivity::class.java).apply {
            putExtra(DhikrLockScreenActivity.EXTRA_DHIKR_TEXT, dhikrText)
            putExtra(DhikrLockScreenActivity.EXTRA_PLAY_FEEDBACK, false)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val lockPi = PendingIntent.getActivity(
            context,
            7731,
            lockIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val openAppIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPi = PendingIntent.getActivity(
            context,
            7732,
            openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_stat_noor)
            .setColor(android.graphics.Color.parseColor("#0E6E54"))
            .setContentTitle("۞ نور القرآن • وقت الذكر")
            .setContentText(dhikrText)
            .setStyle(
                NotificationCompat.BigTextStyle()
                    .setBigContentTitle("۞ نور القرآن • ذكّر قلبك بالله")
                    .bigText(dhikrText)
            )
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(
                if (withFullScreenIntent) NotificationCompat.CATEGORY_ALARM
                else NotificationCompat.CATEGORY_REMINDER
            )
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setContentIntent(if (withFullScreenIntent) lockPi else openPi)

        if (!sound) builder.setSound(null)
        if (!vibrate) builder.setVibrate(longArrayOf(0L))

        if (withFullScreenIntent) {
            builder.setFullScreenIntent(lockPi, true)
        }

        runCatching {
            nm.notify(LOCK_NOTIF_ID, builder.build())
        }
    }
}
