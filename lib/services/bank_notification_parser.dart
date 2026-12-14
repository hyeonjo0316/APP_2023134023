import '../models/bank_notification.dart';

/// Parses Korean banking, card, SMS, and official KakaoPay notifications into
/// [ParsedBankExpense] instances while filtering out SNS/KakaoTalk chats,
/// advertisements, events, deposits, transfers, balance guides, and
/// cancellations.
class BankNotificationParser {
  /// Creates a [BankNotificationParser].
  const BankNotificationParser();

  static const String _kakaoTalkPackage = 'com.kakao.talk';

  static const Map<String, String> _knownBankNames = {
    'com.kakaobank.channel': '카카오뱅크',
    'com.kakaopay.app': '카카오페이',
    'viva.republica.toss': '토스',
    'com.kbstar.kbbank': 'KB국민',
    'com.kbcard.cxh.appcard': 'KB Pay',
    'com.shinhan.sbanking': '신한은행',
    'com.shcard.smartpay': '신한카드',
    'com.wooribank.smart.npib': '우리은행',
    'com.wooricard.smartapp': '우리카드',
    'com.hanabank.ebk.channel.android.hananbank': '하나은행',
    'com.hanaskcard.rocomo.potal': '하나카드',
    'nh.smart.banking': 'NH농협',
    'nh.smart.nhallonepay': 'NH올원',
    'nh.smart.card': 'NH농협카드',
    'com.ibk.android.ionebank': 'IBK기업',
    'com.samsung.android.spay': '삼성페이',
    'kr.co.samsungcard.mpocket': '삼성카드',
    'com.hyundaicard.appcard': '현대카드',
    'com.lcacApp': '롯데카드',
    'com.bccard.android.bc': 'BC카드',
    'kvp.jjy.MispAndroid320': '페이북',
    'com.naverfin.payapp': '네이버페이',
  };

  static const Set<String> _smsPackages = {
    'com.samsung.android.messaging',
    'com.google.android.apps.messaging',
    'com.android.mms',
    'com.android.messaging',
    'com.lge.message',
    'com.sonyericsson.conversations',
    'com.htc.sense.mms',
    'com.asus.message',
    'com.oneplus.mms',
    'com.miui.mms',
  };

  static const Set<String> _blockedSnsPackages = {
    'com.instagram.android',
    'com.facebook.orca',
    'com.facebook.katana',
    'org.telegram.messenger',
    'jp.naver.line.android',
    'com.discord',
    'com.twitter.android',
    'com.nhn.android.band',
    'com.towneers.www',
    'com.whatsapp',
    'com.slack',
    'com.nateon.android',
    'com.kakao.story',
    'com.snapchat.android',
    'com.zhiliaoapp.musically',
    'com.nhn.android.search',
  };

  static final RegExp _cancellationPattern = RegExp(
    r'(승인\s*취소|결제\s*취소|예매\s*취소|주문\s*취소|취소|환불)',
  );

  static final RegExp _adOrEventPattern = RegExp(
    r'(\(광고\)|\[광고\]|무료\s*수신\s*거부|수신\s*거부|이벤트|프로모션|경품|당첨|쿠폰|사전\s*예약|가입\s*하면|캐시백\s*(?:이벤트|혜택|지급|받기)|놓치지\s*마세요|광고)',
  );

  static final RegExp _headerStripPattern = RegExp(r'입출금\s*알림|입출금');

  static final RegExp _nonExpenseTransferPattern = RegExp(
    r'(입금|받았어요|들어왔어요|받음|송금|이체|예금\s*이자|적립|충전|정산|더치페이|보냈어요|보내기|받기)',
  );

  static final RegExp _balanceGuidePattern = RegExp(
    r'(잔액\s*안내|잔고\s*안내|잔액\s*알림|잔액\s*조회|한도\s*안내|출금\s*가능\s*금액)',
  );

  static final RegExp _expensePattern = RegExp(
    r'(출금|결제(?:\s*완료)?|승인(?:\s*완료|\s*금액)?|사용|일시불|할부)',
  );

  static final RegExp _smsFinanceIndicatorPattern = RegExp(
    r'(\[[^\]]*(?:카드|은행|뱅크|페이|금융|증권|신협|새마을|우체국|수협|농협|저축|Web발신|web발신)[^\]]*\]|\[[^\]]*(?:국민|KB|신한|삼성|현대|롯데|우리|하나|농협|NH|기업|IBK|비씨|BC|씨티|SC|케이|카카오|토스|네이버|수협|신협|새마을|우체국|전북|광주|대구|부산|경남|제주)[^\]]*(?:체크|신용|법인|승인|결제)[^\]]*\]|국민카드|KB\s*국민|신한카드|삼성카드|현대카드|롯데카드|우리카드|하나카드|농협카드|BC카드|비씨카드|씨티카드|카카오뱅크|토스뱅크|케이뱅크|카카오페이|네이버페이|체크카드|신용카드|법인카드|승인번호|일시불|할부)',
  );

  static final RegExp _kakaoOfficialChannelTitlePattern = RegExp(
    r'(카카오페이|카카오뱅크|토스|네이버페이|페이코|카드|은행|뱅크|알림톡)',
  );

  static final RegExp _kakaoOfficialTagStartPattern = RegExp(
    r'^\s*\[(?:카카오페이|[^\]]*(?:카드|은행|뱅크|페이))\]',
  );

  static final RegExp _balancePattern = RegExp(
    r'(?:잔액|잔고|남은\s*한도|누적\s*(?:금액|사용)|계좌\s*잔액)\s*[:：]?\s*[\d,]+\s*원',
  );

  static final RegExp _amountPattern = RegExp(r'([\d,]+)\s*원');

  static final RegExp _bracketTagPattern = RegExp(r'\[([^\]]+)\]');

  static final RegExp _dateTimePattern = RegExp(
    r'(\d{2,4}[./-]\d{1,2}[./-]\d{1,2}|\d{1,2}/\d{1,2}|\d{1,2}:\d{2})',
  );

  static final RegExp _cardSuffixPattern = RegExp(r'\(\d{3,4}\)');

  static final RegExp _boilerplatePattern = RegExp(
    r'(Web\s*발신|web\s*발신|입출금\s*알림|출금|결제|승인|사용|지출|완료|금액|안내|알림|일시불|할부|체크\s*카드|체크|신용\s*카드|신용|법인\s*카드|님께|에서|원)',
  );

  /// Returns `true` if [packageName] belongs to a recognized banking, card, or
  /// payment application.
  bool isFinancePackage(String packageName) =>
      _knownBankNames.containsKey(packageName);

  /// Returns `true` if [packageName] belongs to a standard SMS/MMS messaging
  /// application rather than a social/SNS messenger.
  bool isSmsPackage(String packageName) {
    if (packageName.isEmpty ||
        packageName == _kakaoTalkPackage ||
        _blockedSnsPackages.contains(packageName) ||
        _knownBankNames.containsKey(packageName)) {
      return false;
    }
    return _smsPackages.contains(packageName) ||
        packageName.contains('.mms') ||
        packageName.contains('.message') ||
        packageName.contains('messaging') ||
        packageName.endsWith('.sms');
  }

  /// Attempts to parse [event] as a genuine payment or withdrawal expense.
  ///
  /// Returns `null` for SNS/chat messages, advertisements, events, deposits,
  /// transfers, balance-only guides, cancellations, refunds, or alerts lacking
  /// a valid positive won amount.
  ParsedBankExpense? parse(BankNotificationEvent event) {
    final combined = '${event.title} ${event.body}'.trim();
    if (combined.isEmpty) return null;

    if (_blockedSnsPackages.contains(event.packageName)) {
      return null;
    }

    final isFinance = isFinancePackage(event.packageName);
    final isSms = isSmsPackage(event.packageName);
    final isKakaoTalk = event.packageName == _kakaoTalkPackage;
    if (!isFinance && !isSms && !isKakaoTalk) {
      return null;
    }

    if (_cancellationPattern.hasMatch(combined) ||
        _adOrEventPattern.hasMatch(combined) ||
        _balanceGuidePattern.hasMatch(combined)) {
      return null;
    }

    final withoutHeader = combined.replaceAll(_headerStripPattern, ' ');
    if (_nonExpenseTransferPattern.hasMatch(withoutHeader)) {
      return null;
    }

    final withoutBalance = withoutHeader.replaceAll(_balancePattern, ' ');
    if (!_expensePattern.hasMatch(withoutBalance)) {
      return null;
    }

    if (isSms && !_smsFinanceIndicatorPattern.hasMatch(combined)) {
      return null;
    }

    if (isKakaoTalk && !_isOfficialKakaoTalkPayment(event.title, event.body)) {
      return null;
    }

    final amountMatch = _amountPattern.firstMatch(withoutBalance);
    if (amountMatch == null) return null;

    final rawDigits = amountMatch.group(1)!.replaceAll(',', '');
    final amount = int.tryParse(rawDigits);
    if (amount == null || amount <= 0) return null;

    final bankName = _resolveBankName(event, combined);
    final merchant = _extractMerchant(
      source: event.body.isNotEmpty ? event.body : event.title,
      bankName: bankName,
    );

    final memo = merchant.isEmpty
        ? (bankName.isEmpty ? '은행 자동 지출' : '$bankName 결제')
        : (bankName.isEmpty ? merchant : '$bankName · $merchant');

    return ParsedBankExpense(
      amount: amount,
      memo: memo,
      bankName: bankName,
      rawText: combined,
      receivedAt: event.receivedAt,
    );
  }

  bool _isOfficialKakaoTalkPayment(String title, String body) {
    final trimmedTitle = title.trim();
    final hasOfficialChannelTitle = _kakaoOfficialChannelTitlePattern.hasMatch(
      trimmedTitle,
    );
    final isGenericTitle = trimmedTitle.isEmpty || trimmedTitle == '카카오톡';
    final hasOfficialTagPrefix = _kakaoOfficialTagStartPattern.hasMatch(body);

    return hasOfficialChannelTitle || (isGenericTitle && hasOfficialTagPrefix);
  }

  String _resolveBankName(BankNotificationEvent event, String combined) {
    final mapped = _knownBankNames[event.packageName];
    if (mapped != null) return mapped;

    for (final match in _bracketTagPattern.allMatches(combined)) {
      final candidate = match.group(1)!.trim();
      if (candidate.isEmpty) continue;
      if (candidate.toLowerCase() == 'web발신' || candidate == '입출금알림') {
        continue;
      }
      return candidate;
    }

    if (event.appName.isNotEmpty && !isSmsPackage(event.packageName)) {
      return event.appName;
    }
    return '';
  }

  String _extractMerchant({required String source, required String bankName}) {
    var cleaned = source
        .replaceAll(_balancePattern, ' ')
        .replaceAll(_bracketTagPattern, ' ')
        .replaceAll(_amountPattern, ' ')
        .replaceAll(_dateTimePattern, ' ')
        .replaceAll(_cardSuffixPattern, ' ')
        .replaceAll(_boilerplatePattern, ' ');

    if (bankName.isNotEmpty) {
      cleaned = cleaned.replaceAll(bankName, ' ');
    }

    cleaned = cleaned
        .replaceAll(RegExp(r'\(\s*\)'), ' ')
        .replaceAll(RegExp(r'[*·•|/,:]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return cleaned;
  }
}
