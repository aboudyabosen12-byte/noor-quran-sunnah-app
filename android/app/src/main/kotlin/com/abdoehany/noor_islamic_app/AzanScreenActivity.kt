package com.abdoehany.noor_islamic_app

import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.content.res.ResourcesCompat

/**
 * شاشة الأذان الملكية الكاملة (تظهر فوق شاشة القفل وتوقظ الشاشة)
 * تعرض اسم الصلاة، الوقت، المدينة، اسم المؤذن، ودعاء ما بعد الأذان مع زر إيقاف واضح
 */
class AzanScreenActivity : Activity() {

    private fun dp(v: Int): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            v.toFloat(),
            resources.displayMetrics
        ).toInt()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
            val km = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
            km.requestDismissKeyguard(this, null)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

        val prayerKey = intent?.getStringExtra(AzanPlaybackService.EXTRA_PRAYER_KEY) ?: "dhuhr"
        val prayerName = intent?.getStringExtra(AzanPlaybackService.EXTRA_PRAYER_NAME) ?: "الظهر"
        val prayerTime = intent?.getStringExtra(AzanPlaybackService.EXTRA_PRAYER_TIME) ?: ""
        val cityName = intent?.getStringExtra(AzanPlaybackService.EXTRA_CITY_NAME) ?: ""
        val muezzinName = intent?.getStringExtra(AzanPlaybackService.EXTRA_MUEZZIN_NAME) ?: ""

        val cairoFont = runCatching { ResourcesCompat.getFont(this, R.font.cairo_ui) }.getOrNull()
        val amiriFont = runCatching { ResourcesCompat.getFont(this, R.font.amiri_bold) }.getOrNull()

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setPadding(dp(26), dp(36), dp(26), dp(36))
            background = GradientDrawable(
                GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(
                    Color.parseColor("#0A4D3B"),
                    Color.parseColor("#062E23"),
                    Color.parseColor("#031912")
                )
            )
        }

        // شارة علوية فاخرة
        val emblem = TextView(this).apply {
            text = "۞"
            textSize = 48f
            setTextColor(Color.parseColor("#ECD07A"))
            gravity = Gravity.CENTER
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor("#24ECD07A"))
                setStroke(dp(2), Color.parseColor("#DEC068"))
            }
        }
        root.addView(
            emblem,
            LinearLayout.LayoutParams(dp(96), dp(96)).apply { bottomMargin = dp(20) }
        )

        val subHeader = TextView(this).apply {
            text = "حان الآن موعد الأذان"
            textSize = 16f
            setTextColor(Color.parseColor("#ECD07A"))
            if (cairoFont != null) typeface = cairoFont
            gravity = Gravity.CENTER
        }
        root.addView(subHeader)

        val titleView = TextView(this).apply {
            text = "أذان $prayerName"
            textSize = 42f
            setTextColor(Color.WHITE)
            if (amiriFont != null) typeface = amiriFont
            gravity = Gravity.CENTER
            setPadding(0, dp(4), 0, dp(4))
        }
        root.addView(titleView)

        if (prayerKey == "fajr") {
            val fajrNote = TextView(this).apply {
                text = "«الصَّلَاةُ خَيْرٌ مِنَ النَّوْمِ»"
                textSize = 19f
                setTextColor(Color.parseColor("#F5DF98"))
                if (amiriFont != null) typeface = amiriFont
                gravity = Gravity.CENTER
                setPadding(0, dp(4), 0, dp(6))
            }
            root.addView(fajrNote)
        }

        val metaText = listOfNotNull(
            prayerTime.takeIf { it.isNotBlank() },
            cityName.takeIf { it.isNotBlank() }
        ).joinToString("  •  ")
        if (metaText.isNotBlank()) {
            val metaView = TextView(this).apply {
                text = metaText
                textSize = 16f
                setTextColor(Color.parseColor("#D8EAE3"))
                if (cairoFont != null) typeface = cairoFont
                gravity = Gravity.CENTER
            }
            root.addView(metaView)
        }

        if (muezzinName.isNotBlank()) {
            val muezzinPill = TextView(this).apply {
                text = "بصوت: $muezzinName"
                textSize = 13f
                setTextColor(Color.parseColor("#ECD07A"))
                if (cairoFont != null) typeface = cairoFont
                setPadding(dp(16), dp(6), dp(16), dp(6))
                background = GradientDrawable().apply {
                    cornerRadius = dp(20).toFloat()
                    setColor(Color.parseColor("#1FFFFFFF"))
                    setStroke(dp(1), Color.parseColor("#55ECD07A"))
                }
            }
            root.addView(
                muezzinPill,
                LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
                ).apply { topMargin = dp(14); bottomMargin = dp(22) }
            )
        }

        // بطاقة دعاء بعد الأذان
        val duaCard = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(18), dp(16), dp(18), dp(16))
            background = GradientDrawable().apply {
                cornerRadius = dp(20).toFloat()
                setColor(Color.parseColor("#24000000"))
                setStroke(dp(1), Color.parseColor("#66DEC068"))
            }
        }
        duaCard.addView(TextView(this).apply {
            text = "دعاء بعد الأذان"
            textSize = 12.5f
            setTextColor(Color.parseColor("#ECD07A"))
            if (cairoFont != null) typeface = cairoFont
            gravity = Gravity.CENTER
        })
        duaCard.addView(TextView(this).apply {
            text = "اللَّهُمَّ رَبَّ هَٰذِهِ الدَّعْوَةِ التَّامَّةِ، وَالصَّلَاةِ الْقَائِمَةِ، آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ، وَابْعَثْهُ مَقَامًا مَحْمُودًا الَّذِي وَعَدْتَهُ."
            textSize = 17f
            setTextColor(Color.WHITE)
            if (amiriFont != null) typeface = amiriFont
            gravity = Gravity.CENTER
            setLineSpacing(dp(4).toFloat(), 1.25f)
            setPadding(0, dp(8), 0, 0)
        })
        root.addView(
            duaCard,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(28) }
        )

        // زر إيقاف الأذان الذهبي الكبير
        val stopBtn = TextView(this).apply {
            text = "إيقاف الأذان"
            textSize = 17.5f
            setTextColor(Color.parseColor("#08241B"))
            if (cairoFont != null) typeface = cairoFont
            gravity = Gravity.CENTER
            setPadding(dp(36), dp(14), dp(36), dp(14))
            background = GradientDrawable(
                GradientDrawable.Orientation.LEFT_RIGHT,
                intArrayOf(
                    Color.parseColor("#B88C22"),
                    Color.parseColor("#ECD07A"),
                    Color.parseColor("#B88C22")
                )
            ).apply {
                cornerRadius = dp(28).toFloat()
            }
            setOnClickListener {
                AzanPlaybackService.stop(this@AzanScreenActivity)
                finish()
            }
        }
        root.addView(
            stopBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply { bottomMargin = dp(12) }
        )

        // زر فتح التطبيق
        val openBtn = TextView(this).apply {
            text = "فتح التطبيق والأذكار"
            textSize = 14f
            setTextColor(Color.WHITE)
            if (cairoFont != null) typeface = cairoFont
            gravity = Gravity.CENTER
            setPadding(dp(20), dp(10), dp(20), dp(10))
            background = GradientDrawable().apply {
                cornerRadius = dp(24).toFloat()
                setColor(Color.parseColor("#1FFFFFFF"))
                setStroke(dp(1), Color.parseColor("#55FFFFFF"))
            }
            setOnClickListener {
                startActivity(
                    Intent(this@AzanScreenActivity, MainActivity::class.java).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                    }
                )
                finish()
            }
        }
        root.addView(
            openBtn,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )

        setContentView(root)
    }
}
