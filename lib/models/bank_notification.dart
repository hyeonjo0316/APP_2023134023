/// Raw notification payload forwarded from Android's
/// `NotificationListenerService` or a local test simulation.
class BankNotificationEvent {
  /// Creates a [BankNotificationEvent].
  const BankNotificationEvent({
    required this.packageName,
    required this.appName,
    required this.title,
    required this.body,
    required this.receivedAt,
  });

  /// Creates a [BankNotificationEvent] from a platform channel map.
  factory BankNotificationEvent.fromMap(Map<Object?, Object?> map) {
    final rawMillis = map['receivedAt'];
    final millis = rawMillis is int
        ? rawMillis
        : (rawMillis is num ? rawMillis.toInt() : null);

    return BankNotificationEvent(
      packageName: (map['packageName'] as String? ?? '').trim(),
      appName: (map['appName'] as String? ?? '').trim(),
      title: (map['title'] as String? ?? '').trim(),
      body: (map['body'] as String? ?? '').trim(),
      receivedAt: millis != null
          ? DateTime.fromMillisecondsSinceEpoch(millis)
          : DateTime.now(),
    );
  }

  /// Android package name of the app that posted the notification.
  final String packageName;

  /// Human-readable application label resolved on Android, if available.
  final String appName;

  /// Notification title text.
  final String title;

  /// Notification body/big text content.
  final String body;

  /// Timestamp when the notification was posted.
  final DateTime receivedAt;
}

/// Structured withdrawal or payment parsed from a [BankNotificationEvent].
class ParsedBankExpense {
  /// Creates a [ParsedBankExpense].
  const ParsedBankExpense({
    required this.amount,
    required this.memo,
    required this.bankName,
    required this.rawText,
    required this.receivedAt,
  });

  /// Parsed spending amount in Korean won.
  final int amount;

  /// Suggested expense memo combining bank source and merchant/details.
  final String memo;

  /// Identified bank, card, or payment service name.
  final String bankName;

  /// Original combined notification text for user inspection.
  final String rawText;

  /// Timestamp when the original notification was posted.
  final DateTime receivedAt;
}
