import '../models/bank_notification.dart';

/// Parses Korean banking and payment notifications into [ParsedBankExpense]
/// instances while filtering out deposits, refunds, and cancellations.
class BankNotificationParser {
  /// Creates a [BankNotificationParser].
  const BankNotificationParser();

  static const Map<String, String> _knownBankNames = {
    'com.kakaobank.channel': '카카오뱅크',
    'viva.republica.toss': '토스',
    'com.kbstar.kbbank': 'KB국민',
    'com.kbcard.cxh.appcard': 'KB Pay',
    'com.shinhan.sbanking': '신한은행',
    'com.shcard.smartpay': '신한카드',
    'com.wooribank.smart.npib': '우리은행',
    'com.hanabank.ebk.channel.android.hananbank': '하나은행',
    'nh.smart.banking': 'NH농협',
    'nh.smart.nhallonepay': 'NH올원',
    'com.ibk.android.ionebank': 'IBK기업',
    'com.samsung.android.spay': '삼성페이',
    'kr.co.samsungcard.mpocket': '삼성카드',
    'com.hyundaicard.appcard': '현대카드',
    'com.lcacApp': '롯데카드',
    'com.nhn.android.search': '네이버페이',
    'com.kakao.talk': '카카오페이',
  };

  static final RegExp _cancellationPattern = RegExp(r'(승인\s*취소|결제\s*취소|취소|환불)');

  static final RegExp _headerStripPattern = RegExp(r'입출금\s*알림|입출금');

  static final RegExp _depositPattern = RegExp(
    r'(입금|받았어요|들어왔어요|받음|송금\s*받기|예금\s*이자|적립)',
  );

  static final RegExp _expensePattern = RegExp(r'(출금|결제|승인|사용|지출|이체|송금|체크)');

  static final RegExp _balancePattern = RegExp(
    r'(?:잔액|잔고|남은\s*한도|계좌\s*잔액)\s*[:：]?\s*[\d,]+\s*원',
  );

  static final RegExp _amountPattern = RegExp(r'([\d,]+)\s*원');

  static final RegExp _bracketTagPattern = RegExp(r'\[([^\]]+)\]');

  static final RegExp _dateTimePattern = RegExp(
    r'(\d{2,4}[./-]\d{1,2}[./-]\d{1,2}|\d{1,2}/\d{1,2}|\d{1,2}:\d{2})',
  );

  static final RegExp _cardSuffixPattern = RegExp(r'\(\d{3,4}\)');

  static final RegExp _boilerplatePattern = RegExp(
    r'(입출금\s*알림|출금|결제|승인|사용|지출|일시불|할부|체크\s*카드|체크|신용|자동\s*이체|이체|님께|에서|원)',
  );

  /// Attempts to parse [event] as an expense transaction.
  ///
  /// Returns `null` if [event] represents a deposit, refund, cancellation,
  /// balance-only alert, or lacks a valid positive won amount.
  ParsedBankExpense? parse(BankNotificationEvent event) {
    final combined = '${event.title} ${event.body}'.trim();
    if (combined.isEmpty) return null;

    if (_cancellationPattern.hasMatch(combined)) {
      return null;
    }

    final withoutHeader = combined.replaceAll(_headerStripPattern, ' ');
    final hasDeposit = _depositPattern.hasMatch(withoutHeader);
    final hasExpense = _expensePattern.hasMatch(withoutHeader);

    if (hasDeposit && !hasExpense) {
      return null;
    }
    if (hasDeposit &&
        withoutHeader.contains('입금') &&
        !withoutHeader.contains('출금')) {
      return null;
    }
    if (!hasExpense && !_knownBankNames.containsKey(event.packageName)) {
      return null;
    }

    final withoutBalance = combined.replaceAll(_balancePattern, ' ');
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

  String _resolveBankName(BankNotificationEvent event, String combined) {
    final mapped = _knownBankNames[event.packageName];
    if (mapped != null) return mapped;

    final bracketMatch = _bracketTagPattern.firstMatch(combined);
    if (bracketMatch != null) {
      final candidate = bracketMatch.group(1)!.trim();
      if (candidate.isNotEmpty) return candidate;
    }

    if (event.appName.isNotEmpty) {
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
        .replaceAll(RegExp(r'[*·•|/,:]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return cleaned;
  }
}
