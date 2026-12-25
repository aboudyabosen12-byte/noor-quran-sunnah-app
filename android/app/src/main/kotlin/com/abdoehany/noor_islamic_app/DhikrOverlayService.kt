package com.abdoehany.noor_islamic_app

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.app.Service
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import androidx.core.content.res.ResourcesCompat

/**
 * خدمة عرض الذكر العائم فوق جميع التطبيقات على شاشة الجوال
 * - خط عربي فاخر (Amiri Bold + Cairo)
 * - زر إغلاق واضح (✕)
 * - السحب للأسفل للإغلاق الفوري (Swipe Down to Dismiss)
 */
class DhikrOverlayService : Service() {

    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private val handler = Handler(Looper.getMainLooper())
    private val autoDismissRunnable = Runnable { dismissOverlay(slideDown = true) }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val text = intent?.getStringExtra(EXTRA_DHIKR_TEXT)
            ?: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ"

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
            stopSelf()
            return START_NOT_STICKY
        }

        showFloatingCard(text)
        return START_NOT_STICKY
    }

    private fun dp(value: Int): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics
        ).toInt()

    private fun showFloatingCard(dhikrText: String) {
        removeViewImmediately()
        handler.removeCallbacks(autoDismissRunnable)

        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(18), dp(10), dp(18), dp(16))
            gravity = Gravity.CENTER_HORIZONTAL
            background = GradientDrawable(
                GradientDrawable.Orientation.TR_BL,
                intArrayOf(
                    Color.parseColor("#0E6E54"),
                    Color.parseColor("#084B3A"),
                    Color.parseColor("#052E24")
                )
            ).apply {
                cornerRadius = dp(22).toFloat()
                setStroke(dp(2), Color.parseColor("#D4AF5A"))
            }
            elevation = dp(12).toFloat()
        }

        // مقبض السحب للأسفل
        val handle = View(this).apply {
            background = GradientDrawable().apply {
                cornerRadius = dp(3).toFloat()
                setColor(Color.parseColor("#80E5C15E"))
            }
        }
        root.addView(
            handle,
            LinearLayout.LayoutParams(dp(42), dp(4)).apply {
                bottomMargin = dp(8)
            }
        )

        // الصف العلوي: العنوان + زر النسخ + زر الإغلاق (X)
        val headerRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
        }

        val cairoFont = runCatching { ResourcesCompat.getFont(this, R.font.cairo_ui) }.getOrNull()
        val amiriFont = runCatching { ResourcesCompat.getFont(this, R.font.amiri_bold) }.getOrNull()

        val titleView = TextView(this).apply {
            text = "✦ نور • ذكّر قلبك بالله"
            setTextColor(Color.parseColor("#E5C15E"))
            textSize = 12f
            if (cairoFont != null) typeface = cairoFont
            gravity = Gravity.START
        }
        headerRow.addView(
            titleView,
            LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        )

        val copyBtn = TextView(this).apply {
            text = "نسخ"
            setTextColor(Color.parseColor("#F5EFE0"))
            textSize = 11.5f
            if (cairoFont != null) typeface = cairoFont
            setPadding(dp(10), dp(4), dp(10), dp(4))
            background = GradientDrawable().apply {
                cornerRadius = dp(10).toFloat()
                setColor(Color.parseColor("#28FFFFFF"))
            }
            setOnClickListener {
                val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                cm.setPrimaryClip(ClipData.newPlainText("dhikr", dhikrText))
                Toast.makeText(this@DhikrOverlayService, "تم نسخ الذكر", Toast.LENGTH_SHORT).show()
            }
        }
        headerRow.addView(
            copyBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { marginStart = dp(8) }
        )

        val closeBtn = TextView(this).apply {
            text = "✕"
            setTextColor(Color.WHITE)
            textSize = 16f
            gravity = Gravity.CENTER
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor("#44FFFFFF"))
            }
            setOnClickListener { dismissOverlay(slideDown = false) }
        }
        headerRow.addView(
            closeBtn,
            LinearLayout.LayoutParams(dp(32), dp(32)).apply {
                marginStart = dp(8)
            }
        )

        root.addView(
            headerRow,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        // نص الذكر بخط أميري فاخر وواضح
        val dhikrView = TextView(this).apply {
            text = dhikrText
            setTextColor(Color.WHITE)
            textSize = 21f
            if (amiriFont != null) typeface = amiriFont
            gravity = Gravity.CENTER
            textDirection = View.TEXT_DIRECTION_RTL
            setLineSpacing(dp(4).toFloat(), 1.15f)
            setPadding(dp(4), dp(10), dp(4), dp(6))
        }
        root.addView(
            dhikrView,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        // تلميح السحب للأسفل
        val hintView = TextView(this).apply {
            text = "اسحب لأسفل للإخفاء"
            setTextColor(Color.parseColor("#99FFFFFF"))
            textSize = 10f
            if (cairoFont != null) typeface = cairoFont
            gravity = Gravity.CENTER
        }
        root.addView(hintView)

        val layoutType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val params = WindowManager.LayoutParams(
            resources.displayMetrics.widthPixels - dp(24),
            WindowManager.LayoutParams.WRAP_CONTENT,
            layoutType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            y = dp(48)
        }

        // السحب للأسفل لإغلاق الذكر (Swipe Down to Dismiss)
        var startRawY = 0f
        var currentDeltaY = 0f
        root.setOnTouchListener { v, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    startRawY = event.rawY
                    currentDeltaY = 0f
                    handler.removeCallbacks(autoDismissRunnable)
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    currentDeltaY = (event.rawY - startRawY).coerceAtLeast(-dp(24).toFloat())
                    v.translationY = currentDeltaY
                    v.alpha = (1f - (currentDeltaY / dp(180).toFloat()).coerceIn(0f, 0.7f))
                    true
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    if (currentDeltaY > dp(65)) {
                        dismissOverlay(slideDown = true)
                    } else {
                        v.animate().translationY(0f).alpha(1f).setDuration(180).start()
                        handler.postDelayed(autoDismissRunnable, AUTO_DISMISS_MS)
                    }
                    true
                }
                else -> false
            }
        }

        overlayView = root
        root.alpha = 0f
        root.translationY = -dp(50).toFloat()

        try {
            windowManager?.addView(root, params)
            root.animate().alpha(1f).translationY(0f).setDuration(300).start()
            handler.postDelayed(autoDismissRunnable, AUTO_DISMISS_MS)
        } catch (_: Exception) {
            stopSelf()
        }
    }

    private fun dismissOverlay(slideDown: Boolean) {
        handler.removeCallbacks(autoDismissRunnable)
        val view = overlayView ?: run {
            stopSelf()
            return
        }
        val targetY = if (slideDown) dp(220).toFloat() else -dp(90).toFloat()
        view.animate()
            .translationY(targetY)
            .alpha(0f)
            .setDuration(240)
            .setListener(object : AnimatorListenerAdapter() {
                override fun onAnimationEnd(animation: Animator) {
                    removeViewImmediately()
                    stopSelf()
                }
            })
            .start()
    }

    private fun removeViewImmediately() {
        overlayView?.let {
            runCatching { windowManager?.removeView(it) }
        }
        overlayView = null
    }

    override fun onDestroy() {
        handler.removeCallbacks(autoDismissRunnable)
        removeViewImmediately()
        super.onDestroy()
    }

    companion object {
        const val EXTRA_DHIKR_TEXT = "extra_dhikr_text"
        private const val AUTO_DISMISS_MS = 12_000L
    }
}
