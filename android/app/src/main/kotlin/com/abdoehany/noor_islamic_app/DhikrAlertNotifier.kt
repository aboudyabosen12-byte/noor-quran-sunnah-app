package com.abdoehany.noor_islamic_app

import android.app.KeyguardManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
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
 * المنسّق المركزي لإشعارات وتنبيهات الذكر في التطبيق (الإصدار 7.0):
 * - يدعم نغمات مخصصة مدمجة (نسمة إيمانية، رنين الفجر، قطرة سكينة، وتر هادئ، نغمة النظام، صامت)
 * - يدعم الظهور المزدوج: بطاقة عائمة احترافية فوق التطبيقات + إشعار مرئي في شريط الإشعارات معاً
 * - يدعم 4 ثيمات للبطاقة العائمة، 3 مواقع على الشاشة، مدة العرض، وحجم الخط
 * - يمنع التكرار بين المنبّه الدقيق والخدمة الصامتة واختبارات التأجيل
 */
object DhikrAlertNotifier {

    const val PREFS_NAME = "noor_overlay_prefs"
    const val KEY_ENABLED = "enabled"
    const val KEY_KEEP_ALIVE = "keep_alive"
    const val KEY_LOCK_SCREEN_ENABLED = "lock_screen_enabled"
    const val KEY_ALSO_SHOW_NOTIFICATION = "also_show_notification"
    const val KEY_TONE_ID = "tone_id" // breeze, fajr, serenity, soft, system, none
    const val KEY_OVERLAY_STYLE = "overlay_style" // emerald, obsidian, ivory, midnight
    const val KEY_OVERLAY_POSITION = "overlay_position" // top, center, bottom
    const val KEY_OVERLAY_DURATION_SEC = "overlay_duration_sec"
    const val KEY_OVERLAY_FONT_SIZE = "overlay_font_size"
    const val KEY_OVERLAY_TASBIH_COUNT = "overlay_tasbih_count"
    const val KEY_INTERVAL = "interval"
    const val KEY_QUIET_ENABLED = "quiet_enabled"
    const val KEY_QUIET_START = "quiet_start"
    const val KEY_QUIET_END = "quiet_end"
    const val KEY_SOUND = "sound_enabled"
    const val KEY_VIBRATE = "vibrate_enabled"
    const val KEY_DHIKRS = "dhikrs"
    const val KEY_LAST_SHOWN_MS = "last_shown_ms"
    const val KEY_LAST_TEST_MS = "last_test_ms"

    private const val CHANNEL_PREFIX = "noor_dhikr_v7_"
    private const val LOCK_NOTIF_ID = 7730
    private var previewPlayer: MediaPlayer? = null

    fun areNotificationsEnabled(context: Context): Boolean {
        return runCatching {
            NotificationManagerCompat.from(context).areNotificationsEnabled()
        }.getOrDefault(true)
    }

    fun isScreenLockedOrOff(context: Context): Boolean {
        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val km = context.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        return !pm.isInteractive || km.isKeyguardLocked
    }

    fun canUseFullScreenIntent(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            return nm.canUseFullScreenIntent()
        }
        return true
    }

    fun resolveToneUri(context: Context, toneId: String): Uri? {
        return when (toneId) {
            "none" -> null
            "system" -> RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            "fajr" -> Uri.parse("android.resource://${context.packageName}/${R.raw.dhikr_tone_fajr}")
            "serenity" -> Uri.parse("android.resource://${context.packageName}/${R.raw.dhikr_tone_serenity}")
            "soft" -> Uri.parse("android.resource://${context.packageName}/${R.raw.dhikr_tone_soft}")
            else -> Uri.parse("android.resource://${context.packageName}/${R.raw.dhikr_tone_breeze}")
        }
    }

    fun toneLabel(toneId: String): String = when (toneId) {
        "breeze" -> "نسمة إيمانية"
        "fajr" -> "رنين الفجر"
        "serenity" -> "قطرة سكينة"
        "soft" -> "وتر هادئ"
        "system" -> "نغمة النظام"
        else -> "صامت"
    }

    fun previewTone(context: Context, toneId: String) {
        runCatching {
            previewPlayer?.stop()
            previewPlayer?.release()
        }
        previewPlayer = null
        val uri = resolveToneUri(context, toneId) ?: return
        runCatching {
            if (toneId == "system") {
                RingtoneManager.getRingtone(context, uri)?.play()
                return
            }
            val mp = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(context, uri)
                setOnCompletionListener {
                    it.release()
                    if (previewPlayer === it) previewPlayer = null
                }
                prepare()
                start()
            }
            previewPlayer = mp
        }
    }

    private fun channelIdFor(sound: Boolean, vibrate: Boolean, toneId: String): String {
        val effTone = if (!sound || toneId == "none") "none" else toneId
        return "${CHANNEL_PREFIX}${effTone}_${if (vibrate) "v" else "n"}"
    }

    private fun ensureChannel(
        context: Context,
        sound: Boolean,
        vibrate: Boolean,
        toneId: String
    ): String {
        val channelId = channelIdFor(sound, vibrate, toneId)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(channelId) == null) {
                val effTone = if (!sound || toneId == "none") "none" else toneId
                val label = "تنبيهات الأذكار (${toneLabel(effTone)}${if (vibrate) " + اهتزاز" else ""})"
                val ch = NotificationChannel(
                    channelId,
                    label,
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "إشعارات الأذكار اليومية بنغمة مخصصة على الشاشة وشاشة القفل"
                    lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
                    enableVibration(vibrate)
                    setBypassDnd(false)
                    if (vibrate) {
                        vibrationPattern = longArrayOf(0, 140, 90, 140)
                    }
                    val uri = if (effTone == "none") null else resolveToneUri(context, effTone)
                    if (uri != null) {
                        setSound(
                            uri,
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

    fun playSoftFeedback(
        context: Context,
        sound: Boolean,
        vibrate: Boolean,
        toneId: String = "breeze"
    ) {
        if (vibrate) {
            runCatching {
                val pattern = longArrayOf(0, 130, 80, 130)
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
        if (sound && toneId != "none") {
            previewTone(context, toneId)
        }
    }

    fun pickRandomDhikr(context: Context): String {
        val pool = DhikrOverlayAlarmReceiver.getDhikrPool(context)
        return pool[Random.nextInt(pool.size)]
    }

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
            if (lastTest > 0L && now - lastTest < 3_000L) return
            prefs.edit().putLong(KEY_LAST_TEST_MS, now).apply()
        } else {
            if (!prefs.getBoolean(KEY_ENABLED, true)) return
            val intervalMinutes = prefs.getInt(KEY_INTERVAL, 15).coerceIn(1, 240)
            val lastShown = prefs.getLong(KEY_LAST_SHOWN_MS, 0L)
            val cooldownMs = max(25_000L, (intervalMinutes * 60_000L * 0.65).toLong())
            if (lastShown > 0L && now - lastShown < cooldownMs) return
        }

        val text = dhikrText ?: pickRandomDhikr(context)
        val sound = prefs.getBoolean(KEY_SOUND, true)
        val vibrate = prefs.getBoolean(KEY_VIBRATE, true)
        val toneId = prefs.getString(KEY_TONE_ID, "breeze") ?: "breeze"
        val lockEnabled = prefs.getBoolean(KEY_LOCK_SCREEN_ENABLED, true)
        val alsoNotify = prefs.getBoolean(KEY_ALSO_SHOW_NOTIFICATION, true)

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
            showOnLockScreen(context, text, sound, vibrate, toneId)
        } else {
            val canOverlay = Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(context)
            if (canOverlay) {
                // إذا كان المستخدم مفعّلاً "الظهور في شريط الإشعارات أيضاً": نعرض الاثنين معاً (الصوت عبر الإشعار لتفادي التكرار)
                if (alsoNotify) {
                    postPublicNotification(
                        context = context,
                        dhikrText = text,
                        sound = sound,
                        vibrate = vibrate,
                        toneId = toneId,
                        withFullScreenIntent = false
                    )
                }
                val started = launchOverlay(
                    context = context,
                    text = text,
                    playFeedback = !alsoNotify || !areNotificationsEnabled(context)
                )
                if (!started && !alsoNotify) {
                    postPublicNotification(
                        context = context,
                        dhikrText = text,
                        sound = sound,
                        vibrate = vibrate,
                        toneId = toneId,
                        withFullScreenIntent = false
                    )
                }
            } else {
                postPublicNotification(
                    context = context,
                    dhikrText = text,
                    sound = sound,
                    vibrate = vibrate,
                    toneId = toneId,
                    withFullScreenIntent = false
                )
            }
        }
    }

    fun showOnLockScreen(
        context: Context,
        dhikrText: String,
        sound: Boolean,
        vibrate: Boolean,
        toneId: String = "breeze"
    ) {
        postPublicNotification(
            context = context,
            dhikrText = dhikrText,
            sound = sound,
            vibrate = vibrate,
            toneId = toneId,
            withFullScreenIntent = true
        )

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
        toneId: String = "breeze",
        withFullScreenIntent: Boolean
    ) {
        val channelId = ensureChannel(context, sound, vibrate, toneId)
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

        val copyPi = PendingIntent.getBroadcast(
            context,
            7735,
            Intent(context, DhikrNotificationActionReceiver::class.java).apply {
                action = DhikrNotificationActionReceiver.ACTION_COPY
                putExtra(DhikrNotificationActionReceiver.EXTRA_DHIKR_TEXT, dhikrText)
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val tasbihPi = PendingIntent.getBroadcast(
            context,
            7736,
            Intent(context, DhikrNotificationActionReceiver::class.java).apply {
                action = DhikrNotificationActionReceiver.ACTION_TASBIH
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_stat_noor)
            .setColor(android.graphics.Color.parseColor("#0E6E54"))
            .setContentTitle("۞ نور المؤذن • ذكّر قلبك بالله")
            .setContentText(dhikrText)
            .setStyle(
                NotificationCompat.BigTextStyle()
                    .setBigContentTitle("۞ ذكّر قلبك بالله")
                    .bigText(dhikrText)
                    .setSummaryText("نور القرآن والمؤذن")
            )
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(
                if (withFullScreenIntent) NotificationCompat.CATEGORY_ALARM
                else NotificationCompat.CATEGORY_REMINDER
            )
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setContentIntent(if (withFullScreenIntent) lockPi else openPi)
            .addAction(0, "سبّح +١", tasbihPi)
            .addAction(0, "نسخ", copyPi)

        if (!sound || toneId == "none") builder.setSound(null)
        if (!vibrate) builder.setVibrate(longArrayOf(0L))
        if (withFullScreenIntent) {
            builder.setFullScreenIntent(lockPi, true)
        }

        runCatching {
            nm.notify(LOCK_NOTIF_ID, builder.build())
        }
    }
}
