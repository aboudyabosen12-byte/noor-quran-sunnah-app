package com.abdoehany.noor_islamic_app

import android.app.Activity
import android.app.KeyguardManager
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import androidx.core.content.res.ResourcesCompat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.abs

/**
 * شاشة عرض الذكر الفاخرة فوق شاشة القفل (Lock Screen)
 * - توقظ الشاشة وتظهر فوق القفل عند حلول وقت الذكر والهاتف مقفول
 * - تعرض الوقت الحالي + الذكر بخط أميري ذهبي داخل إطار إسلامي فاخر
 * - أزرار: إغلاق (✕)، نسخ، ذكر آخر، فتح التطبيق + السحب للأسفل للإخفاء
 * - تُغلق تلقائياً بعد 22 ثانية للحفاظ على البطارية
 */
class DhikrLockScreenActivity : Activity() {

    private val handler = Handler(Looper.getMainLooper())
    private val autoCloseRunnable = Runnable { finishSafely() }
    private lateinit var dhikrView: TextView
    private var currentDhikr: String = ""

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        configureLockScreenWindow()

        currentDhikr = intent?.getStringExtra(EXTRA_DHIKR_TEXT)
            ?: DhikrAlertNotifier.pickRandomDhikr(this)

        val playFeedback = intent?.getBooleanExtra(EXTRA_PLAY_FEEDBACK, false) ?: false
        if (playFeedback) {
            val prefs = getSharedPreferences(DhikrAlertNotifier.PREFS_NAME, Context.MODE_PRIVATE)
            DhikrAlertNotifier.playSoftFeedback(
                this,
                sound = prefs.getBoolean(DhikrAlertNotifier.KEY_SOUND, true),
                vibrate = prefs.getBoolean(DhikrAlertNotifier.KEY_VIBRATE, true),
                toneId = prefs.getString(DhikrAlertNotifier.KEY_TONE_ID, "breeze") ?: "breeze"
            )
        }

        setContentView(buildContentView())
        handler.postDelayed(autoCloseRunnable, AUTO_CLOSE_MS)
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        setIntent(intent)
        val newText = intent?.getStringExtra(EXTRA_DHIKR_TEXT)
        if (!newText.isNullOrBlank()) {
            currentDhikr = newText
            if (::dhikrView.isInitialized) {
                dhikrView.text = currentDhikr
            }
        }
        handler.removeCallbacks(autoCloseRunnable)
        handler.postDelayed(autoCloseRunnable, AUTO_CLOSE_MS)
    }

    private fun configureLockScreenWindow() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
            )
        }
        window.addFlags(
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN
        )
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT
    }

    private fun dp(value: Int): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics
        ).toInt()

    private fun buildContentView(): View {
        val cairoFont = runCatching { ResourcesCompat.getFont(this, R.font.cairo_ui) }.getOrNull()
        val amiriFont = runCatching { ResourcesCompat.getFont(this, R.font.amiri_bold) }.getOrNull()

        // خلفية زمردية ليلية فاخرة شبه شفافة
        val backdrop = FrameLayout(this).apply {
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(
                    Color.parseColor("#EC05231B"),
                    Color.parseColor("#F5073528"),
                    Color.parseColor("#F0041A14")
                )
            )
            setPadding(dp(18), dp(24), dp(18), dp(24))
        }

        // الضغط على الخلفية خارج البطاقة يُغلق الشاشة
        backdrop.setOnClickListener { finishSafely() }

        val contentColumn = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
        }

        // الساعة والتاريخ أعلى شاشة القفل
        val timeText = SimpleDateFormat("hh:mm a", Locale("ar")).format(Date())
        val clockView = TextView(this).apply {
            text = timeText
            setTextColor(Color.parseColor("#EED484"))
            textSize = 36f
            if (cairoFont != null) typeface = cairoFont
            gravity = Gravity.CENTER
        }
        contentColumn.addView(
            clockView,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(4) }
        )

        val subtitleView = TextView(this).apply {
            text = "۞ نور القرآن والسنة • حان وقت ذكر الله ۞"
            setTextColor(Color.parseColor("#CCFAF4E6"))
            textSize = 13.5f
            if (cairoFont != null) typeface = cairoFont
            gravity = Gravity.CENTER
        }
        contentColumn.addView(
            subtitleView,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(24) }
        )

        // بطاقة الذكر الإسلامية المذهّبة
        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(22), dp(14), dp(22), dp(18))
            background = GradientDrawable(
                GradientDrawable.Orientation.TR_BL,
                intArrayOf(
                    Color.parseColor("#11795D"),
                    Color.parseColor("#0A4F3C"),
                    Color.parseColor("#062E23")
                )
            ).apply {
                cornerRadius = dp(26).toFloat()
                setStroke(dp(2), Color.parseColor("#E5C468"))
            }
            elevation = dp(18).toFloat()
            isClickable = true
        }

        // مقبض السحب
        val handle = View(this).apply {
            background = GradientDrawable().apply {
                cornerRadius = dp(3).toFloat()
                setColor(Color.parseColor("#99E8C86E"))
            }
        }
        card.addView(
            handle,
            LinearLayout.LayoutParams(dp(48), dp(4)).apply { bottomMargin = dp(12) }
        )

        // الصف العلوي داخل البطاقة: شارة + زر الإغلاق الكبير (✕)
        val topRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            layoutDirection = View.LAYOUT_DIRECTION_RTL
        }

        val badge = TextView(this).apply {
            text = "✦ ذكّر قلبك بالله ✦"
            setTextColor(Color.parseColor("#F0D37E"))
            textSize = 13f
            if (cairoFont != null) typeface = cairoFont
        }
        topRow.addView(
            badge,
            LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        )

        val closeBtn = TextView(this).apply {
            text = "✕"
            setTextColor(Color.WHITE)
            textSize = 18f
            gravity = Gravity.CENTER
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor("#4DFFFFFF"))
                setStroke(dp(1), Color.parseColor("#99ECD07A"))
            }
            setOnClickListener { finishSafely() }
        }
        topRow.addView(closeBtn, LinearLayout.LayoutParams(dp(38), dp(38)))
        card.addView(
            topRow,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        // خط ذهبي زخرفي
        card.addView(
            View(this).apply {
                background = GradientDrawable(
                    GradientDrawable.Orientation.LEFT_RIGHT,
                    intArrayOf(
                        Color.TRANSPARENT,
                        Color.parseColor("#99E5C468"),
                        Color.TRANSPARENT
                    )
                )
            },
            LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(1)).apply {
                topMargin = dp(12)
                bottomMargin = dp(12)
            }
        )

        // نص الذكر بخط أميري واضح وكبير
        dhikrView = TextView(this).apply {
            text = currentDhikr
            setTextColor(Color.WHITE)
            textSize = 24f
            if (amiriFont != null) typeface = amiriFont
            gravity = Gravity.CENTER
            textDirection = View.TEXT_DIRECTION_RTL
            setLineSpacing(dp(6).toFloat(), 1.2f)
            setPadding(dp(6), dp(8), dp(6), dp(14))
        }
        card.addView(
            dhikrView,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        // خط ذهبي سفلي
        card.addView(
            View(this).apply {
                background = GradientDrawable(
                    GradientDrawable.Orientation.LEFT_RIGHT,
                    intArrayOf(
                        Color.TRANSPARENT,
                        Color.parseColor("#66E5C468"),
                        Color.TRANSPARENT
                    )
                )
            },
            LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(1)).apply {
                bottomMargin = dp(14)
            }
        )

        // صف الأزرار السفلية: ذكر آخر | نسخ | فتح التطبيق
        val actionsRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            layoutDirection = View.LAYOUT_DIRECTION_RTL
        }

        fun makeActionBtn(label: String, filled: Boolean = false, onClick: () -> Unit): TextView {
            return TextView(this).apply {
                text = label
                textSize = 12.5f
                if (cairoFont != null) typeface = cairoFont
                gravity = Gravity.CENTER
                setPadding(dp(12), dp(9), dp(12), dp(9))
                if (filled) {
                    setTextColor(Color.parseColor("#1B1404"))
                    background = GradientDrawable().apply {
                        cornerRadius = dp(14).toFloat()
                        setColor(Color.parseColor("#E5C468"))
                    }
                } else {
                    setTextColor(Color.WHITE)
                    background = GradientDrawable().apply {
                        cornerRadius = dp(14).toFloat()
                        setColor(Color.parseColor("#2AFFFFFF"))
                        setStroke(dp(1), Color.parseColor("#66E5C468"))
                    }
                }
                setOnClickListener { onClick() }
            }
        }

        val nextBtn = makeActionBtn("ذكر آخر") {
            currentDhikr = DhikrAlertNotifier.pickRandomDhikr(this)
            dhikrView.text = currentDhikr
            handler.removeCallbacks(autoCloseRunnable)
            handler.postDelayed(autoCloseRunnable, AUTO_CLOSE_MS)
        }
        val copyBtn = makeActionBtn("نسخ") {
            val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            cm.setPrimaryClip(ClipData.newPlainText("dhikr", currentDhikr))
            Toast.makeText(this, "تم نسخ الذكر", Toast.LENGTH_SHORT).show()
        }
        val openBtn = makeActionBtn("فتح التطبيق", filled = true) {
            val openIntent = Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val km = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && km.isKeyguardLocked) {
                km.requestDismissKeyguard(this, object : KeyguardManager.KeyguardDismissCallback() {
                    override fun onDismissSucceeded() {
                        startActivity(openIntent)
                        finishSafely()
                    }
                })
            } else {
                startActivity(openIntent)
                finishSafely()
            }
        }

        actionsRow.addView(
            nextBtn,
            LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f).apply {
                marginEnd = dp(6)
            }
        )
        actionsRow.addView(
            copyBtn,
            LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 0.85f).apply {
                marginEnd = dp(6)
            }
        )
        actionsRow.addView(
            openBtn,
            LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.15f)
        )
        card.addView(
            actionsRow,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        val hint = TextView(this).apply {
            text = "اسحب البطاقة للأسفل أو اضغط ✕ للإغلاق"
            setTextColor(Color.parseColor("#AAFAF4E6"))
            textSize = 11f
            if (cairoFont != null) typeface = cairoFont
            gravity = Gravity.CENTER
        }
        card.addView(
            hint,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { topMargin = dp(12) }
        )

        // دعم السحب للأسفل أو جانباً لإغلاق البطاقة
        var startX = 0f
        var startY = 0f
        var deltaX = 0f
        var deltaY = 0f
        card.setOnTouchListener { v, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    startX = event.rawX
                    startY = event.rawY
                    deltaX = 0f
                    deltaY = 0f
                    handler.removeCallbacks(autoCloseRunnable)
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    deltaX = event.rawX - startX
                    deltaY = (event.rawY - startY).coerceAtLeast(-dp(24).toFloat())
                    v.translationX = deltaX * 0.65f
                    v.translationY = deltaY
                    val dist = maxOf(deltaY.coerceAtLeast(0f), abs(deltaX) * 0.65f)
                    v.alpha = (1f - (dist / dp(220).toFloat()).coerceIn(0f, 0.72f))
                    true
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    if (deltaY > dp(70) || abs(deltaX) > dp(120)) {
                        v.animate()
                            .translationX(if (abs(deltaX) > dp(120)) deltaX * 2f else 0f)
                            .translationY(if (deltaY > dp(70)) dp(280).toFloat() else 0f)
                            .alpha(0f)
                            .setDuration(220)
                            .withEndAction { finishSafely() }
                            .start()
                    } else {
                        v.animate().translationX(0f).translationY(0f).alpha(1f).setDuration(180).start()
                        handler.postDelayed(autoCloseRunnable, AUTO_CLOSE_MS)
                    }
                    true
                }
                else -> false
            }
        }

        contentColumn.addView(
            card,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        val devFooter = TextView(this).apply {
            text = "نور القرآن والسنة • تطوير عبده هانى"
            setTextColor(Color.parseColor("#88FAF4E6"))
            textSize = 11f
            if (cairoFont != null) typeface = cairoFont
            gravity = Gravity.CENTER
        }
        contentColumn.addView(
            devFooter,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { topMargin = dp(20) }
        )

        backdrop.addView(
            contentColumn,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.CENTER
            )
        )

        return backdrop
    }

    private fun finishSafely() {
        handler.removeCallbacks(autoCloseRunnable)
        if (!isFinishing) {
            finish()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                overrideActivityTransition(OVERRIDE_TRANSITION_CLOSE, 0, android.R.anim.fade_out)
            } else {
                @Suppress("DEPRECATION")
                overridePendingTransition(0, android.R.anim.fade_out)
            }
        }
    }

    override fun onDestroy() {
        handler.removeCallbacks(autoCloseRunnable)
        super.onDestroy()
    }

    companion object {
        const val EXTRA_DHIKR_TEXT = "extra_dhikr_text"
        const val EXTRA_PLAY_FEEDBACK = "extra_play_feedback"
        private const val AUTO_CLOSE_MS = 22_000L
    }
}
