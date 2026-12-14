package com.example.my_personal_app

/**
 * Parsed withdrawal or payment expense extracted from a banking notification.
 */
data class ParsedBankExpenseData(
    val amount: Int,
    val memo: String,
    val bankName: String,
    val rawText: String,
    val receivedAt: Long,
)

/**
 * Native Kotlin mirror of Dart's `BankNotificationParser` that filters sender
 * packages (finance apps, SMS apps, official KakaoPay AlimTalk) and inspects
 * message content so only real spending/withdrawal alerts trigger popups.
 */
object BankNotificationParser {
    private const val KAKAO_TALK_PACKAGE = "com.kakao.talk"

    private val KNOWN_BANK_NAMES = mapOf(
        "com.kakaobank.channel" to "카카오뱅크",
        "com.kakaopay.app" to "카카오페이",
        "viva.republica.toss" to "토스",
        "com.kbstar.kbbank" to "KB국민",
        "com.kbcard.cxh.appcard" to "KB Pay",
        "com.shinhan.sbanking" to "신한은행",
        "com.shcard.smartpay" to "신한카드",
        "com.wooribank.smart.npib" to "우리은행",
        "com.wooricard.smartapp" to "우리카드",
        "com.hanabank.ebk.channel.android.hananbank" to "하나은행",
        "com.hanaskcard.rocomo.potal" to "하나카드",
        "nh.smart.banking" to "NH농협",
        "nh.smart.nhallonepay" to "NH올원",
        "nh.smart.card" to "NH농협카드",
        "com.ibk.android.ionebank" to "IBK기업",
        "com.samsung.android.spay" to "삼성페이",
        "kr.co.samsungcard.mpocket" to "삼성카드",
        "com.hyundaicard.appcard" to "현대카드",
        "com.lcacApp" to "롯데카드",
        "com.bccard.android.bc" to "BC카드",
        "kvp.jjy.MispAndroid320" to "페이북",
        "com.naverfin.payapp" to "네이버페이",
    )

    private val SMS_PACKAGES = setOf(
        "com.samsung.android.messaging",
        "com.google.android.apps.messaging",
        "com.android.mms",
        "com.android.messaging",
        "com.lge.message",
        "com.sonyericsson.conversations",
        "com.htc.sense.mms",
        "com.asus.message",
        "com.oneplus.mms",
        "com.miui.mms",
    )

    private val BLOCKED_SNS_PACKAGES = setOf(
        "com.instagram.android",
        "com.facebook.orca",
        "com.facebook.katana",
        "org.telegram.messenger",
        "jp.naver.line.android",
        "com.discord",
        "com.twitter.android",
        "com.nhn.android.band",
        "com.towneers.www",
        "com.whatsapp",
        "com.slack",
        "com.nateon.android",
        "com.kakao.story",
        "com.snapchat.android",
        "com.zhiliaoapp.musically",
        "com.nhn.android.search",
    )

    private val CANCELLATION_PATTERN = Regex(
        """(승인\s*취소|결제\s*취소|예매\s*취소|주문\s*취소|취소|환불)""",
    )
    private val AD_OR_EVENT_PATTERN = Regex(
        """(\(광고\)|\[광고\]|무료\s*수신\s*거부|수신\s*거부|이벤트|프로모션|경품|당첨|쿠폰|사전\s*예약|가입\s*하면|캐시백\s*(?:이벤트|혜택|지급|받기)|놓치지\s*마세요|광고)""",
    )
    private val HEADER_STRIP_PATTERN = Regex("""입출금\s*알림|입출금""")
    private val NON_EXPENSE_TRANSFER_PATTERN = Regex(
        """(입금|받았어요|들어왔어요|받음|송금|이체|예금\s*이자|적립|충전|정산|더치페이|보냈어요|보내기|받기)""",
    )
    private val BALANCE_GUIDE_PATTERN = Regex(
        """(잔액\s*안내|잔고\s*안내|잔액\s*알림|잔액\s*조회|한도\s*안내|출금\s*가능\s*금액)""",
    )
    private val EXPENSE_PATTERN = Regex(
        """(출금|결제(?:\s*완료)?|승인(?:\s*완료|\s*금액)?|사용|일시불|할부)""",
    )
    private val SMS_FINANCE_INDICATOR_PATTERN = Regex(
        """(\[[^\]]*(?:카드|은행|뱅크|페이|금융|증권|신협|새마을|우체국|수협|농협|저축|Web발신|web발신)[^\]]*\]|\[[^\]]*(?:국민|KB|신한|삼성|현대|롯데|우리|하나|농협|NH|기업|IBK|비씨|BC|씨티|SC|케이|카카오|토스|네이버|수협|신협|새마을|우체국|전북|광주|대구|부산|경남|제주)[^\]]*(?:체크|신용|법인|승인|결제)[^\]]*\]|국민카드|KB\s*국민|신한카드|삼성카드|현대카드|롯데카드|우리카드|하나카드|농협카드|BC카드|비씨카드|씨티카드|카카오뱅크|토스뱅크|케이뱅크|카카오페이|네이버페이|체크카드|신용카드|법인카드|승인번호|일시불|할부)""",
    )
    private val KAKAO_OFFICIAL_CHANNEL_TITLE_PATTERN = Regex(
        """(카카오페이|카카오뱅크|토스|네이버페이|페이코|카드|은행|뱅크|알림톡)""",
    )
    private val KAKAO_OFFICIAL_TAG_START_PATTERN = Regex(
        """^\s*\[(?:카카오페이|[^\]]*(?:카드|은행|뱅크|페이))\]""",
    )
    private val BALANCE_PATTERN = Regex(
        """(?:잔액|잔고|남은\s*한도|누적\s*(?:금액|사용)|계좌\s*잔액)\s*[:：]?\s*[\d,]+\s*원""",
    )
    private val AMOUNT_PATTERN = Regex("""([\d,]+)\s*원""")
    private val BRACKET_TAG_PATTERN = Regex("""\[([^\]]+)\]""")
    private val DATE_TIME_PATTERN = Regex(
        """(\d{2,4}[./-]\d{1,2}[./-]\d{1,2}|\d{1,2}/\d{1,2}|\d{1,2}:\d{2})""",
    )
    private val CARD_SUFFIX_PATTERN = Regex("""\(\d{3,4}\)""")
    private val BOILERPLATE_PATTERN = Regex(
        """(Web\s*발신|web\s*발신|입출금\s*알림|출금|결제|승인|사용|지출|완료|금액|안내|알림|일시불|할부|체크\s*카드|체크|신용\s*카드|신용|법인\s*카드|님께|에서|원)""",
    )
    private val EMPTY_PARENS_PATTERN = Regex("""\(\s*\)""")
    private val SYMBOL_CLEAN_PATTERN = Regex("""[*·•|/,:]+""")
    private val WHITESPACE_PATTERN = Regex("""\s+""")

    fun isFinancePackage(packageName: String): Boolean {
        return KNOWN_BANK_NAMES.containsKey(packageName)
    }

    fun isSmsPackage(packageName: String): Boolean {
        if (packageName.isEmpty() ||
            packageName == KAKAO_TALK_PACKAGE ||
            BLOCKED_SNS_PACKAGES.contains(packageName) ||
            KNOWN_BANK_NAMES.containsKey(packageName)
        ) {
            return false
        }
        return SMS_PACKAGES.contains(packageName) ||
            packageName.contains(".mms") ||
            packageName.contains(".message") ||
            packageName.contains("messaging") ||
            packageName.endsWith(".sms")
    }

    fun parse(
        packageName: String,
        appName: String,
        title: String,
        body: String,
        receivedAt: Long,
    ): ParsedBankExpenseData? {
        val combined = "$title $body".trim()
        if (combined.isEmpty()) return null

        if (BLOCKED_SNS_PACKAGES.contains(packageName)) {
            return null
        }

        val isFinance = isFinancePackage(packageName)
        val isSms = isSmsPackage(packageName)
        val isKakaoTalk = packageName == KAKAO_TALK_PACKAGE
        if (!isFinance && !isSms && !isKakaoTalk) {
            return null
        }

        if (CANCELLATION_PATTERN.containsMatchIn(combined) ||
            AD_OR_EVENT_PATTERN.containsMatchIn(combined) ||
            BALANCE_GUIDE_PATTERN.containsMatchIn(combined)
        ) {
            return null
        }

        val withoutHeader = combined.replace(HEADER_STRIP_PATTERN, " ")
        if (NON_EXPENSE_TRANSFER_PATTERN.containsMatchIn(withoutHeader)) {
            return null
        }

        val withoutBalance = withoutHeader.replace(BALANCE_PATTERN, " ")
        if (!EXPENSE_PATTERN.containsMatchIn(withoutBalance)) {
            return null
        }

        if (isSms && !SMS_FINANCE_INDICATOR_PATTERN.containsMatchIn(combined)) {
            return null
        }

        if (isKakaoTalk && !isOfficialKakaoTalkPayment(title, body)) {
            return null
        }

        val amountMatch = AMOUNT_PATTERN.find(withoutBalance) ?: return null
        val rawDigits = amountMatch.groupValues[1].replace(",", "")
        val amount = rawDigits.toIntOrNull() ?: return null
        if (amount <= 0) return null

        val bankName = resolveBankName(packageName, appName, combined)
        val merchantSource = if (body.isNotEmpty()) body else title
        val merchant = extractMerchant(merchantSource, bankName)

        val memo = when {
            merchant.isEmpty() && bankName.isEmpty() -> "은행 자동 지출"
            merchant.isEmpty() -> "$bankName 결제"
            bankName.isEmpty() -> merchant
            else -> "$bankName · $merchant"
        }

        return ParsedBankExpenseData(
            amount = amount,
            memo = memo,
            bankName = bankName,
            rawText = combined,
            receivedAt = receivedAt,
        )
    }

    private fun isOfficialKakaoTalkPayment(title: String, body: String): Boolean {
        val trimmedTitle = title.trim()
        val hasOfficialChannelTitle = KAKAO_OFFICIAL_CHANNEL_TITLE_PATTERN.containsMatchIn(trimmedTitle)
        val isGenericTitle = trimmedTitle.isEmpty() || trimmedTitle == "카카오톡"
        val hasOfficialTagPrefix = KAKAO_OFFICIAL_TAG_START_PATTERN.containsMatchIn(body)

        return hasOfficialChannelTitle || (isGenericTitle && hasOfficialTagPrefix)
    }

    private fun resolveBankName(
        packageName: String,
        appName: String,
        combined: String,
    ): String {
        KNOWN_BANK_NAMES[packageName]?.let { return it }

        for (match in BRACKET_TAG_PATTERN.findAll(combined)) {
            val candidate = match.groupValues[1].trim()
            if (candidate.isEmpty()) continue
            if (candidate.equals("Web발신", ignoreCase = true) ||
                candidate == "입출금알림"
            ) {
                continue
            }
            return candidate
        }

        if (appName.isNotEmpty() && !isSmsPackage(packageName)) {
            return appName
        }
        return ""
    }

    private fun extractMerchant(source: String, bankName: String): String {
        var cleaned = source
            .replace(BALANCE_PATTERN, " ")
            .replace(BRACKET_TAG_PATTERN, " ")
            .replace(AMOUNT_PATTERN, " ")
            .replace(DATE_TIME_PATTERN, " ")
            .replace(CARD_SUFFIX_PATTERN, " ")
            .replace(BOILERPLATE_PATTERN, " ")

        if (bankName.isNotEmpty()) {
            cleaned = cleaned.replace(bankName, " ")
        }

        return cleaned
            .replace(EMPTY_PARENS_PATTERN, " ")
            .replace(SYMBOL_CLEAN_PATTERN, " ")
            .replace(WHITESPACE_PATTERN, " ")
            .trim()
    }
}
