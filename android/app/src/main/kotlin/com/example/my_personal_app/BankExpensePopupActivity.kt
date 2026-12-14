package com.example.my_personal_app

import android.app.Activity
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.text.InputType
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.Button
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.widget.Toast

/**
 * Centered native Android dialog-style Activity shown over other apps when a
 * bank payment is detected, allowing the user to classify essential/wasted
 * expenses (with an optional one-line plea) without launching Flutter.
 */
class BankExpensePopupActivity : Activity() {

    private data class PopupItem(
        val notificationId: Int,
        val amount: Int,
        val memo: String,
        val bankName: String,
        val rawText: String,
        val spentAt: Long,
        val preselectedType: String?,
    )

    private val pendingQueue = ArrayDeque<PopupItem>()
    private var currentItem: PopupItem? = null
    private var selectedType: String? = null
    private var shouldLaunchWasteCourt: Boolean = false

    private lateinit var badgeView: TextView
    private lateinit var amountView: TextView
    private lateinit var rawTextView: TextView
    private lateinit var memoInput: EditText
    private lateinit var essentialButton: Button
    private lateinit var wastedButton: Button
    private lateinit var pleaSection: LinearLayout
    private lateinit var pleaInput: EditText
    private lateinit var errorView: TextView
    private lateinit var saveButton: Button

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setLayout(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
        )

        setContentView(buildContentView())

        val initialItem = extractItem(intent)
        if (initialItem == null) {
            finish()
            return
        }
        showItem(initialItem)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val nextItem = extractItem(intent) ?: return
        if (currentItem == null) {
            showItem(nextItem)
        } else {
            pendingQueue.addLast(nextItem)
        }
    }

    private fun extractItem(sourceIntent: Intent): PopupItem? {
        val amount = sourceIntent.getIntExtra(EXTRA_AMOUNT, 0)
        if (amount <= 0) return null
        return PopupItem(
            notificationId = sourceIntent.getIntExtra(EXTRA_NOTIFICATION_ID, -1),
            amount = amount,
            memo = sourceIntent.getStringExtra(EXTRA_MEMO).orEmpty(),
            bankName = sourceIntent.getStringExtra(EXTRA_BANK_NAME).orEmpty(),
            rawText = sourceIntent.getStringExtra(EXTRA_RAW_TEXT).orEmpty(),
            spentAt = sourceIntent.getLongExtra(EXTRA_SPENT_AT, System.currentTimeMillis()),
            preselectedType = sourceIntent.getStringExtra(EXTRA_PRESELECT_TYPE),
        )
    }

    private fun showItem(item: PopupItem) {
        currentItem = item
        if (item.notificationId != -1) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            manager?.cancel(item.notificationId)
        }

        badgeView.text = if (item.bankName.isEmpty()) {
            "은행 알림 감지"
        } else {
            "${item.bankName} 알림 감지"
        }
        amountView.text = BankNotificationPopupManager.formatWon(item.amount)
        rawTextView.text = item.rawText
        rawTextView.visibility = if (item.rawText.isEmpty()) View.GONE else View.VISIBLE
        memoInput.setText(item.memo)
        pleaInput.setText("")
        errorView.visibility = View.GONE

        selectExpenseType(item.preselectedType)
    }

    private fun selectExpenseType(type: String?) {
        selectedType = type
        errorView.visibility = View.GONE

        val essentialSelected = type == "essential"
        val wastedSelected = type == "wasted"

        essentialButton.background = roundedBoxDrawable(
            fillColor = if (essentialSelected) COLOR_ESSENTIAL_TINT else Color.WHITE,
            strokeColor = if (essentialSelected) COLOR_ESSENTIAL else COLOR_BORDER,
            strokeWidthDp = if (essentialSelected) 2 else 1,
            radiusDp = 12,
        )
        essentialButton.setTextColor(COLOR_ESSENTIAL)

        wastedButton.background = roundedBoxDrawable(
            fillColor = if (wastedSelected) COLOR_WASTED_TINT else Color.WHITE,
            strokeColor = if (wastedSelected) COLOR_WASTED else COLOR_BORDER,
            strokeWidthDp = if (wastedSelected) 2 else 1,
            radiusDp = 12,
        )
        wastedButton.setTextColor(COLOR_WASTED)

        pleaSection.visibility = if (wastedSelected) View.VISIBLE else View.GONE
        updateSaveButtonLabel()
    }

    private fun updateSaveButtonLabel() {
        saveButton.text = if (selectedType == "wasted" && pleaInput.text.toString().trim().isEmpty()) {
            "변명 없이 저장"
        } else {
            "등록하기"
        }
    }

    private fun handleSave() {
        val item = currentItem ?: return
        val chosenType = selectedType
        if (chosenType == null) {
            errorView.text = "필수 지출 또는 낭비 지출을 선택해 주세요."
            errorView.visibility = View.VISIBLE
            return
        }

        val finalMemo = memoInput.text.toString().trim().ifEmpty { item.memo }
        val pleaMemo = if (chosenType == "wasted") {
            pleaInput.text.toString().trim()
        } else {
            ""
        }

        val totalWastedCount = BankNotificationBridge.saveConfirmedExpense(
            context = applicationContext,
            amount = item.amount,
            memo = finalMemo,
            type = chosenType,
            spentAtMillis = item.spentAt,
            pleaMemo = pleaMemo,
        )

        if (chosenType == "wasted" &&
            totalWastedCount > 0 &&
            totalWastedCount % 5 == 0
        ) {
            shouldLaunchWasteCourt = true
        }

        val wonText = BankNotificationPopupManager.formatWon(item.amount)
        val label = if (chosenType == "wasted") "낭비 지출" else "필수 지출"
        Toast.makeText(
            this,
            "$label($wonText)을 기기에 저장했습니다.",
            Toast.LENGTH_SHORT,
        ).show()

        advanceOrFinish()
    }

    private fun advanceOrFinish() {
        val next = pendingQueue.removeFirstOrNull()
        if (next != null) {
            showItem(next)
            return
        }
        currentItem = null
        if (shouldLaunchWasteCourt) {
            shouldLaunchWasteCourt = false
            val launchIntent = Intent(this, MainActivity::class.java).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP,
                )
            }
            startActivity(launchIntent)
        }
        finish()
    }

    private fun buildContentView(): View {
        val root = FrameLayout(this).apply {
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            )
            setPadding(dp(20), dp(24), dp(20), dp(24))
        }

        val scrollView = ScrollView(this).apply {
            isFillViewport = false
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
                Gravity.CENTER,
            )
        }

        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = roundedBoxDrawable(
                fillColor = Color.WHITE,
                strokeColor = Color.TRANSPARENT,
                strokeWidthDp = 0,
                radiusDp = 22,
            )
            elevation = dp(12).toFloat()
            setPadding(dp(20), dp(20), dp(20), dp(18))
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            )
        }

        badgeView = TextView(this).apply {
            background = roundedBoxDrawable(
                fillColor = COLOR_PRIMARY_TINT,
                strokeColor = Color.TRANSPARENT,
                strokeWidthDp = 0,
                radiusDp = 20,
            )
            setTextColor(COLOR_PRIMARY)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
            setTypeface(null, Typeface.BOLD)
            setPadding(dp(10), dp(5), dp(10), dp(5))
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            )
        }
        card.addView(badgeView)

        val titleView = TextView(this).apply {
            text = "결제 알림을 지출로 등록할까요?"
            setTextColor(COLOR_TEXT_DARK)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
            setTypeface(null, Typeface.BOLD)
            setPadding(0, dp(10), 0, dp(12))
        }
        card.addView(titleView)

        val amountBox = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = roundedBoxDrawable(
                fillColor = COLOR_SURFACE,
                strokeColor = Color.TRANSPARENT,
                strokeWidthDp = 0,
                radiusDp = 14,
            )
            setPadding(dp(14), dp(14), dp(14), dp(14))
        }

        val amountCaption = TextView(this).apply {
            text = "인식된 결제 금액"
            setTextColor(COLOR_TEXT_SUB)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
        }
        amountBox.addView(amountCaption)

        amountView = TextView(this).apply {
            setTextColor(COLOR_PRIMARY)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 24f)
            setTypeface(null, Typeface.BOLD)
            setPadding(0, dp(4), 0, dp(4))
        }
        amountBox.addView(amountView)

        rawTextView = TextView(this).apply {
            setTextColor(COLOR_TEXT_MUTED)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
            maxLines = 2
            ellipsize = TextUtils.TruncateAt.END
        }
        amountBox.addView(rawTextView)
        card.addView(amountBox)

        val memoLabel = TextView(this).apply {
            text = "거래 내용 메모"
            setTextColor(COLOR_TEXT_DARK)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            setTypeface(null, Typeface.BOLD)
            setPadding(0, dp(14), 0, dp(6))
        }
        card.addView(memoLabel)

        memoInput = EditText(this).apply {
            hint = "거래 내역 메모"
            background = roundedBoxDrawable(
                fillColor = COLOR_INPUT_BG,
                strokeColor = Color.TRANSPARENT,
                strokeWidthDp = 0,
                radiusDp = 12,
            )
            setTextColor(COLOR_TEXT_DARK)
            setHintTextColor(COLOR_TEXT_MUTED)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            setPadding(dp(14), dp(12), dp(14), dp(12))
            inputType = InputType.TYPE_CLASS_TEXT
            maxLines = 1
        }
        card.addView(memoInput)

        val tagLabel = TextView(this).apply {
            text = "지출 태그 선택"
            setTextColor(COLOR_TEXT_DARK)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            setTypeface(null, Typeface.BOLD)
            setPadding(0, dp(14), 0, dp(8))
        }
        card.addView(tagLabel)

        val choiceRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            )
        }

        essentialButton = Button(this).apply {
            text = "필수 지출"
            isAllCaps = false
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            setTypeface(null, Typeface.BOLD)
            setOnClickListener { selectExpenseType("essential") }
            layoutParams = LinearLayout.LayoutParams(
                0,
                dp(44),
                1f,
            ).apply {
                marginEnd = dp(8)
            }
        }
        choiceRow.addView(essentialButton)

        wastedButton = Button(this).apply {
            text = "낭비 지출"
            isAllCaps = false
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            setTypeface(null, Typeface.BOLD)
            setOnClickListener { selectExpenseType("wasted") }
            layoutParams = LinearLayout.LayoutParams(
                0,
                dp(44),
                1f,
            )
        }
        choiceRow.addView(wastedButton)
        card.addView(choiceRow)

        pleaSection = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            visibility = View.GONE
            setPadding(0, dp(14), 0, 0)
        }

        val pleaLabel = TextView(this).apply {
            text = "판사님께 한 줄 변명 (선택)"
            setTextColor(COLOR_WASTED)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            setTypeface(null, Typeface.BOLD)
            setPadding(0, 0, 0, dp(6))
        }
        pleaSection.addView(pleaLabel)

        pleaInput = EditText(this).apply {
            hint = "입력하거나 비워두고 저장할 수 있어요"
            background = roundedBoxDrawable(
                fillColor = COLOR_WASTED_BG,
                strokeColor = COLOR_WASTED_BORDER,
                strokeWidthDp = 1,
                radiusDp = 12,
            )
            setTextColor(COLOR_TEXT_DARK)
            setHintTextColor(COLOR_TEXT_MUTED)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            setPadding(dp(14), dp(12), dp(14), dp(12))
            inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_MULTI_LINE
            maxLines = 2
            addTextChangedListener(
                object : android.text.TextWatcher {
                    override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
                    override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {}
                    override fun afterTextChanged(s: android.text.Editable?) {
                        updateSaveButtonLabel()
                    }
                },
            )
        }
        pleaSection.addView(pleaInput)
        card.addView(pleaSection)

        errorView = TextView(this).apply {
            setTextColor(COLOR_WASTED)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            setTypeface(null, Typeface.BOLD)
            setPadding(0, dp(10), 0, 0)
            visibility = View.GONE
        }
        card.addView(errorView)

        val actionRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.END
            setPadding(0, dp(18), 0, 0)
        }

        val dismissButton = Button(this).apply {
            text = "무시"
            isAllCaps = false
            background = roundedBoxDrawable(
                fillColor = COLOR_SURFACE,
                strokeColor = Color.TRANSPARENT,
                strokeWidthDp = 0,
                radiusDp = 12,
            )
            setTextColor(COLOR_TEXT_SUB)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            setTypeface(null, Typeface.BOLD)
            setOnClickListener { advanceOrFinish() }
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                dp(42),
            ).apply {
                marginEnd = dp(8)
            }
        }
        actionRow.addView(dismissButton)

        saveButton = Button(this).apply {
            text = "등록하기"
            isAllCaps = false
            background = roundedBoxDrawable(
                fillColor = COLOR_PRIMARY,
                strokeColor = Color.TRANSPARENT,
                strokeWidthDp = 0,
                radiusDp = 12,
            )
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            setTypeface(null, Typeface.BOLD)
            setPadding(dp(18), 0, dp(18), 0)
            setOnClickListener { handleSave() }
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                dp(42),
            )
        }
        actionRow.addView(saveButton)
        card.addView(actionRow)

        scrollView.addView(card)
        root.addView(scrollView)
        return root
    }

    private fun roundedBoxDrawable(
        fillColor: Int,
        strokeColor: Int,
        strokeWidthDp: Int,
        radiusDp: Int,
    ): GradientDrawable {
        return GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = dp(radiusDp).toFloat()
            setColor(fillColor)
            if (strokeWidthDp > 0) {
                setStroke(dp(strokeWidthDp), strokeColor)
            }
        }
    }

    private fun dp(value: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics,
        ).toInt()
    }

    companion object {
        const val EXTRA_NOTIFICATION_ID = "notification_id"
        const val EXTRA_AMOUNT = "amount"
        const val EXTRA_MEMO = "memo"
        const val EXTRA_BANK_NAME = "bank_name"
        const val EXTRA_RAW_TEXT = "raw_text"
        const val EXTRA_SPENT_AT = "spent_at"
        const val EXTRA_PRESELECT_TYPE = "preselect_type"

        private val COLOR_PRIMARY = Color.parseColor("#5267D8")
        private val COLOR_PRIMARY_TINT = Color.parseColor("#EDEFFE")
        private val COLOR_ESSENTIAL = Color.parseColor("#27866D")
        private val COLOR_ESSENTIAL_TINT = Color.parseColor("#E8F6F1")
        private val COLOR_WASTED = Color.parseColor("#D64B50")
        private val COLOR_WASTED_TINT = Color.parseColor("#FDEEEF")
        private val COLOR_WASTED_BG = Color.parseColor("#FFF8F8")
        private val COLOR_WASTED_BORDER = Color.parseColor("#F5C5C8")
        private val COLOR_SURFACE = Color.parseColor("#F5F6FA")
        private val COLOR_INPUT_BG = Color.parseColor("#F7F8FB")
        private val COLOR_BORDER = Color.parseColor("#E1E4EC")
        private val COLOR_TEXT_DARK = Color.parseColor("#282E42")
        private val COLOR_TEXT_SUB = Color.parseColor("#777D8B")
        private val COLOR_TEXT_MUTED = Color.parseColor("#858B98")
    }
}
