package com.abdoehany.noor_islamic_app

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject

/**
 * مستقبل منبهات الأذان والتنبيهات قبل الصلاة باستخدام AlarmManager.setAlarmClock()
 * (أعلى درجة موثوقية على أندرويد 8–16 وسامسونج One UI وشاومي، تعمل حتى في وضع Doze)
 */
class AzanAlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            action == Intent.ACTION_TIME_CHANGED ||
            action == Intent.ACTION_TIMEZONE_CHANGED ||
            action == "android.intent.action.QUICKBOOT_POWERON"
        ) {
            rescheduleFromSaved(context)
            return
        }

        val kind = intent.getStringExtra(EXTRA_KIND) ?: KIND_AZAN
        val prayerKey = intent.getStringExtra(EXTRA_PRAYER_KEY) ?: "dhuhr"
        val prayerName = intent.getStringExtra(EXTRA_PRAYER_NAME) ?: "الظهر"
        val prayerTime = intent.getStringExtra(EXTRA_PRAYER_TIME) ?: ""
        val cityName = intent.getStringExtra(EXTRA_CITY_NAME) ?: ""
        val preMinutes = intent.getIntExtra(EXTRA_PRE_MINUTES, 10)

        if (kind == KIND_PRE_AZAN) {
            postPreAzanNotification(context, prayerName, prayerTime, preMinutes)
            return
        }

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val masterEnabled = prefs.getBoolean(KEY_MASTER_ENABLED, true)
        if (!masterEnabled) return

        val rawName = intent.getStringExtra(EXTRA_RAW_NAME)
            ?: prefs.getString(KEY_DEFAULT_RAW, "azan_abdelbaset")
            ?: "azan_abdelbaset"
        val customPath = intent.getStringExtra(EXTRA_CUSTOM_PATH)
        val muezzinName = intent.getStringExtra(EXTRA_MUEZZIN_NAME)
            ?: prefs.getString(KEY_DEFAULT_MUEZZIN_NAME, "الشيخ عبد الباسط عبد الصمد")
            ?: "الشيخ عبد الباسط عبد الصمد"
        val mode = intent.getStringExtra(EXTRA_MODE) ?: "full"
        val respectSilent = prefs.getBoolean(KEY_RESPECT_SILENT, false)
        val gradual = prayerKey == "fajr" && prefs.getBoolean(KEY_FAJR_GRADUAL, true)
        val vibrate = prefs.getBoolean(KEY_VIBRATE, true)
        val showScreen = prefs.getBoolean(KEY_SHOW_SCREEN, true)

        AzanPlaybackService.start(context) {
            putExtra(AzanPlaybackService.EXTRA_PRAYER_KEY, prayerKey)
            putExtra(AzanPlaybackService.EXTRA_PRAYER_NAME, prayerName)
            putExtra(AzanPlaybackService.EXTRA_PRAYER_TIME, prayerTime)
            putExtra(AzanPlaybackService.EXTRA_CITY_NAME, cityName)
            putExtra(AzanPlaybackService.EXTRA_MUEZZIN_NAME, muezzinName)
            putExtra(AzanPlaybackService.EXTRA_RAW_NAME, rawName)
            if (!customPath.isNullOrBlank()) {
                putExtra(AzanPlaybackService.EXTRA_CUSTOM_PATH, customPath)
            }
            putExtra(AzanPlaybackService.EXTRA_MODE, mode)
            putExtra(AzanPlaybackService.EXTRA_RESPECT_SILENT, respectSilent)
            putExtra(AzanPlaybackService.EXTRA_GRADUAL_VOLUME, gradual)
            putExtra(AzanPlaybackService.EXTRA_VIBRATE, vibrate)
            putExtra(AzanPlaybackService.EXTRA_SHOW_SCREEN, showScreen)
            putExtra(AzanPlaybackService.EXTRA_IS_PREVIEW, false)
        }
    }

    private fun postPreAzanNotification(
        context: Context,
        prayerName: String,
        prayerTime: String,
        minutesBefore: Int
    ) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (nm.getNotificationChannel(PRE_CHANNEL_ID) == null) {
                val uri = Uri.parse("android.resource://${context.packageName}/${R.raw.azan_pre_alert}")
                val ch = NotificationChannel(
                    PRE_CHANNEL_ID,
                    "تذكير ما قبل الأذان",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "تنبيه لطيف قبل موعد الصلاة بدقائق"
                    setSound(
                        uri,
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    enableVibration(true)
                    lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
                }
                nm.createNotificationChannel(ch)
            }
        }
        val openPi = PendingIntent.getActivity(
            context,
            9200,
            Intent(context, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val notif = NotificationCompat.Builder(context, PRE_CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_noor)
            .setColor(android.graphics.Color.parseColor("#0E6E54"))
            .setContentTitle("اقترب موعد صلاة $prayerName")
            .setContentText("تبقى $minutesBefore دقائق على الأذان ($prayerTime) — استعد للوضوء والصلاة")
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setContentIntent(openPi)
            .build()
        runCatching { nm.notify(9201, notif) }
    }

    companion object {
        const val PREFS_NAME = "noor_azan_prefs"
        const val KEY_MASTER_ENABLED = "master_enabled"
        const val KEY_DEFAULT_RAW = "default_raw"
        const val KEY_DEFAULT_MUEZZIN_NAME = "default_muezzin_name"
        const val KEY_RESPECT_SILENT = "respect_silent"
        const val KEY_FAJR_GRADUAL = "fajr_gradual"
        const val KEY_VIBRATE = "vibrate"
        const val KEY_SHOW_SCREEN = "show_screen"
        const val KEY_SCHEDULE_JSON = "schedule_json"

        const val EXTRA_KIND = "extra_kind"
        const val KIND_AZAN = "azan"
        const val KIND_PRE_AZAN = "pre_azan"
        const val EXTRA_PRAYER_KEY = "extra_prayer_key"
        const val EXTRA_PRAYER_NAME = "extra_prayer_name"
        const val EXTRA_PRAYER_TIME = "extra_prayer_time"
        const val EXTRA_CITY_NAME = "extra_city_name"
        const val EXTRA_MUEZZIN_NAME = "extra_muezzin_name"
        const val EXTRA_RAW_NAME = "extra_raw_name"
        const val EXTRA_CUSTOM_PATH = "extra_custom_path"
        const val EXTRA_MODE = "extra_mode"
        const val EXTRA_PRE_MINUTES = "extra_pre_minutes"

        private const val PRE_CHANNEL_ID = "noor_pre_azan_channel"
        private const val BASE_REQUEST_CODE = 8200
        private const val MAX_REQUEST_SLOTS = 40

        fun cancelAll(context: Context) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            for (i in 0 until MAX_REQUEST_SLOTS) {
                val pi = PendingIntent.getBroadcast(
                    context,
                    BASE_REQUEST_CODE + i,
                    Intent(context, AzanAlarmReceiver::class.java),
                    PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
                )
                if (pi != null) {
                    am.cancel(pi)
                    pi.cancel()
                }
            }
        }

        fun scheduleFromJson(context: Context, jsonStr: String) {
            cancelAll(context)
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val now = System.currentTimeMillis()
            val arr = runCatching { JSONArray(jsonStr) }.getOrNull() ?: return
            var slot = 0

            for (i in 0 until arr.length()) {
                if (slot >= MAX_REQUEST_SLOTS) break
                val obj: JSONObject = arr.optJSONObject(i) ?: continue
                val triggerMs = obj.optLong("triggerMs", 0L)
                if (triggerMs <= now + 1000L) continue

                val intent = Intent(context, AzanAlarmReceiver::class.java).apply {
                    putExtra(EXTRA_KIND, obj.optString("kind", KIND_AZAN))
                    putExtra(EXTRA_PRAYER_KEY, obj.optString("prayerKey", "dhuhr"))
                    putExtra(EXTRA_PRAYER_NAME, obj.optString("prayerName", "الظهر"))
                    putExtra(EXTRA_PRAYER_TIME, obj.optString("prayerTime", ""))
                    putExtra(EXTRA_CITY_NAME, obj.optString("cityName", ""))
                    putExtra(EXTRA_MUEZZIN_NAME, obj.optString("muezzinName", ""))
                    putExtra(EXTRA_RAW_NAME, obj.optString("rawName", "azan_abdelbaset"))
                    putExtra(EXTRA_CUSTOM_PATH, obj.optString("customPath", ""))
                    putExtra(EXTRA_MODE, obj.optString("mode", "full"))
                    putExtra(EXTRA_PRE_MINUTES, obj.optInt("preMinutes", 10))
                }
                val pi = PendingIntent.getBroadcast(
                    context,
                    BASE_REQUEST_CODE + slot,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                slot++

                val isAzan = obj.optString("kind", KIND_AZAN) == KIND_AZAN
                scheduleExact(am, triggerMs, pi, isAlarmClock = isAzan, context = context)
            }
        }

        fun rescheduleFromSaved(context: Context) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            if (!prefs.getBoolean(KEY_MASTER_ENABLED, true)) return
            val json = prefs.getString(KEY_SCHEDULE_JSON, null) ?: return
            scheduleFromJson(context, json)
        }

        private fun scheduleExact(
            am: AlarmManager,
            triggerMs: Long,
            pi: PendingIntent,
            isAlarmClock: Boolean,
            context: Context
        ) {
            val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                am.canScheduleExactAlarms()
            } else {
                true
            }
            if (isAlarmClock && canExact) {
                val showIntent = PendingIntent.getActivity(
                    context,
                    9250,
                    Intent(context, MainActivity::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                runCatching {
                    am.setAlarmClock(AlarmManager.AlarmClockInfo(triggerMs, showIntent), pi)
                    return
                }
            }
            if (canExact) {
                runCatching {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerMs, pi)
                    return
                }
            }
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerMs, pi)
        }
    }
}
