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
import kotlin.math.abs

/**
 * خدمة عرض بطاقة الذكر العائمة الفاخرة فوق جميع التطبيقات على شاشة الجوال
 * - تظهر فوق المتصفح وواتساب ويوتيوب والشاشة الرئيسية بدون إيقاف التصفح
 * - خط عربي فاخر (Amiri Bold + Cairo) بزخرفة إسلامية ذهبية
 * - زر إغلاق واضح (✕) + السحب للأسفل أو جانباً للإخفاء الفوري
 */
class DhikrOverlayService : Service() {

    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private val handler = Handler(Looper.getMainLooper())
    private val autoDismissRunnable = Runnable { dismissOverlay(slideDown = true, slideX = 0f) }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val text = intent?.getStringExtra(EXTRA_DHIKR_TEXT)
            ?: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ"

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
            stopSelf()
            return START_NOT_STICKY
        }

        val playFeedback = intent?.getBooleanExtra(EXTRA_PLAY_FEEDBACK, false) ?: false
        if (playFeedback) {
            val prefs = getSharedPreferences(DhikrAlertNotifier.PREFS_NAME, Context.MODE_PRIVATE)
            DhikrAlertNotifier.playSoftFeedback(
                this,
                sound = prefs.getBoolean(DhikrAlertNotifier.KEY_SOUND, true),
                vibrate = prefs.getBoolean(DhikrAlertNotifier.KEY_VIBRATE, true)
            )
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
            setPadding(dp(18), dp(10), dp(18), dp(14))
            gravity = Gravity.CENTER_HORIZONTAL
            background = GradientDrawable(
                GradientDrawable.Orientation.TR_BL,
                intArrayOf(
                    Color.parseColor("#0F7459"),
                    Color.parseColor("#094F3D"),
                    Color.parseColor("#052E24")
                )
            ).apply {
                cornerRadius = dp(22).toFloat()
                setStroke(dp(2), Color.parseColor("#DEC068"))
            }
            elevation = dp(14).toFloat()
        }

        // مقبض السحب للأسفل
        val handle = View(this).apply {
            background = GradientDrawable().apply {
                cornerRadius = dp(3).toFloat()
                setColor(Color.parseColor("#99E8C86E"))
            }
        }
        root.addView(
            handle,
            LinearLayout.LayoutParams(dp(44), dp(4)).apply {
                bottomMargin = dp(8)
            }
        )

        // الصف العلوي: زخرفة + العنوان + زر النسخ + زر الإغلاق (✕)
        val headerRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
        }

        val cairoFont = runCatching { ResourcesCompat.getFont(this, R.font.cairo_ui) }.getOrNull()
        val amiriFont = runCatching { ResourcesCompat.getFont(this, R.font.amiri_bold) }.getOrNull()

        val titleView = TextView(this).apply {
            text = "۞ نور القرآن • ذكّر قلبك بالله"
            setTextColor(Color.parseColor("#ECD07A"))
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
            setTextColor(Color.parseColor("#FAF4E6"))
            textSize = 11.5f
            if (cairoFont != null) typeface = cairoFont
            setPadding(dp(11), dp(4), dp(11), dp(4))
            background = GradientDrawable().apply {
                cornerRadius = dp(11).toFloat()
                setColor(Color.parseColor("#2EFFFFFF"))
                setStroke(dp(1), Color.parseColor("#55ECD07A"))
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
            textSize = 16.5f
            gravity = Gravity.CENTER
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor("#4DFFFFFF"))
                setStroke(dp(1), Color.parseColor("#88ECD07A"))
            }
            setOnClickListener { dismissOverlay(slideDown = false, slideX = 0f) }
        }
        headerRow.addView(
            closeBtn,
            LinearLayout.LayoutParams(dp(34), dp(34)).apply {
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

        // خط زخرفي ذهبي فاصل
        val divider = View(this).apply {
            background = GradientDrawable(
                GradientDrawable.Orientation.LEFT_RIGHT,
                intArrayOf(
                    Color.TRANSPARENT,
                    Color.parseColor("#88DEC068"),
                    Color.TRANSPARENT
                )
            )
        }
        root.addView(
            divider,
            LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(1)).apply {
                topMargin = dp(8)
                bottomMargin = dp(2)
            }
        )

        // نص الذكر بخط أميري فاخر وواضح
        val dhikrView = TextView(this).apply {
            text = dhikrText
            setTextColor(Color.WHITE)
            textSize = 20.5f
            if (amiriFont != null) typeface = amiriFont
            gravity = Gravity.CENTER
            textDirection = View.TEXT_DIRECTION_RTL
            setLineSpacing(dp(4).toFloat(), 1.15f)
            setPadding(dp(4), dp(6), dp(4), dp(6))
        }
        root.addView(
            dhikrView,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        // تلميح السحب للأسفل أو جانباً
        val hintView = TextView(this).apply {
            text = "✦ اسحب لأسفل أو اضغط ✕ للإخفاء ✦"
            setTextColor(Color.parseColor("#AAFAF4E6"))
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
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            y = dp(44)
        }

        // السحب للأسفل أو يميناً/يساراً لإغلاق البطاقة بسلاسة
        var startRawX = 0f
        var startRawY = 0f
        var deltaX = 0f
        var deltaY = 0f
        root.setOnTouchListener { v, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    startRawX = event.rawX
                    startRawY = event.rawY
                    deltaX = 0f
                    deltaY = 0f
                    handler.removeCallbacks(autoDismissRunnable)
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    deltaX = event.rawX - startRawX
                    deltaY = (event.rawY - startRawY).coerceAtLeast(-dp(24).toFloat())
                    v.translationX = deltaX * 0.65f
                    v.translationY = deltaY
                    val dist = maxOf(deltaY.coerceAtLeast(0f), abs(deltaX) * 0.65f)
                    v.alpha = (1f - (dist / dp(180).toFloat()).coerceIn(0f, 0.72f))
                    true
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    when {
                        deltaY > dp(58) -> dismissOverlay(slideDown = true, slideX = 0f)
                        abs(deltaX) > dp(105) -> dismissOverlay(
                            slideDown = false,
                            slideX = if (deltaX > 0) dp(420).toFloat() else -dp(420).toFloat()
                        )
                        else -> {
                            v.animate().translationX(0f).translationY(0f).alpha(1f).setDuration(180).start()
                            handler.postDelayed(autoDismissRunnable, AUTO_DISMISS_MS)
                        }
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
            root.animate().alpha(1f).translationY(0f).setDuration(280).start()
            handler.postDelayed(autoDismissRunnable, AUTO_DISMISS_MS)
        } catch (_: Exception) {
            stopSelf()
        }
    }

    private fun dismissOverlay(slideDown: Boolean, slideX: Float) {
        handler.removeCallbacks(autoDismissRunnable)
        val view = overlayView ?: run {
            stopSelf()
            return
        }
        val targetY = when {
            slideX != 0f -> view.translationY
            slideDown -> dp(220).toFloat()
            else -> -dp(90).toFloat()
        }
        view.animate()
            .translationX(slideX)
            .translationY(targetY)
            .alpha(0f)
            .setDuration(230)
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
        const val EXTRA_PLAY_FEEDBACK = "extra_play_feedback"
        private const val AUTO_DISMISS_MS = 14_000L
    }
}
