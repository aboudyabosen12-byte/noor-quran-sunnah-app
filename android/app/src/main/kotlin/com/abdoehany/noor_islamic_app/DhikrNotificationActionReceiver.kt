package com.abdoehany.noor_islamic_app

import android.content.BroadcastReceiver
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.widget.Toast

/**
 * يستقبل أزرار الإجراءات السريعة مباشرة من شريط إشعارات الأذكار (نسخ / سبّح)
 */
class DhikrNotificationActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_COPY -> {
                val text = intent.getStringExtra(EXTRA_DHIKR_TEXT) ?: return
                val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                cm.setPrimaryClip(ClipData.newPlainText("dhikr", text))
                Toast.makeText(context, "تم نسخ الذكر ✓", Toast.LENGTH_SHORT).show()
            }
            ACTION_TASBIH -> {
                val prefs = context.getSharedPreferences(DhikrAlertNotifier.PREFS_NAME, Context.MODE_PRIVATE)
                val count = prefs.getInt(DhikrAlertNotifier.KEY_OVERLAY_TASBIH_COUNT, 0) + 1
                prefs.edit().putInt(DhikrAlertNotifier.KEY_OVERLAY_TASBIH_COUNT, count).apply()
                Toast.makeText(context, "تقبّل الله • تسبيح رقم $count", Toast.LENGTH_SHORT).show()
            }
        }
    }

    companion object {
        const val ACTION_COPY = "com.abdoehany.noor_islamic_app.DHIKR_COPY"
        const val ACTION_TASBIH = "com.abdoehany.noor_islamic_app.DHIKR_TASBIH"
        const val EXTRA_DHIKR_TEXT = "extra_dhikr_text"
    }
}
