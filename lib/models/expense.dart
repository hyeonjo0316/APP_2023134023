/// Classification for a recorded expense item.
enum ExpenseType {
  /// Necessary spending that fits within planned living costs.
  essential,

  /// Impulse or regrettable spending subject to a waste trial.
  wasted,
}

/// An immutable expense record persisted locally across app restarts.
class Expense {
  /// Creates an [Expense] with the given [amount], [memo], [type], and
  /// [spentAt] timestamp.
  const Expense({
    required this.amount,
    required this.memo,
    required this.type,
    required this.spentAt,
    this.pleaMemo = '',
  });

  /// Creates an [Expense] from a decoded JSON map.
  ///
  /// Throws a [FormatException] when required fields are missing or invalid.
  factory Expense.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amount'];
    final amount = rawAmount is int
        ? rawAmount
        : (rawAmount is num ? rawAmount.toInt() : null);
    if (amount == null || amount <= 0) {
      throw const FormatException('Invalid expense amount.');
    }

    final rawType = json['type'];
    if (rawType is! String) {
      throw const FormatException('Invalid expense type.');
    }
    final type = ExpenseType.values.firstWhere(
      (value) => value.name == rawType,
      orElse: () => throw const FormatException('Unknown expense type.'),
    );

    final rawSpentAt = json['spentAt'];
    final spentAt = rawSpentAt is String ? DateTime.tryParse(rawSpentAt) : null;
    if (spentAt == null) {
      throw const FormatException('Invalid expense timestamp.');
    }

    return Expense(
      amount: amount,
      memo: (json['memo'] as String? ?? '').trim(),
      type: type,
      spentAt: spentAt,
      pleaMemo: (json['pleaMemo'] as String? ?? '').trim(),
    );
  }

  /// The spent amount in Korean won.
  final int amount;

  /// Optional short description written by the user.
  final String memo;

  /// Whether this expense is [ExpenseType.essential] or [ExpenseType.wasted].
  final ExpenseType type;

  /// The timestamp when this expense was recorded.
  final DateTime spentAt;

  /// One-line justification submitted when [type] is [ExpenseType.wasted].
  final String pleaMemo;

  /// Returns a copy of this [Expense] with the given fields replaced.
  Expense copyWith({
    int? amount,
    String? memo,
    ExpenseType? type,
    DateTime? spentAt,
    String? pleaMemo,
  }) {
    return Expense(
      amount: amount ?? this.amount,
      memo: memo ?? this.memo,
      type: type ?? this.type,
      spentAt: spentAt ?? this.spentAt,
      pleaMemo: pleaMemo ?? this.pleaMemo,
    );
  }

  /// Converts this [Expense] into a JSON-encodable map.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'amount': amount,
      'memo': memo,
      'type': type.name,
      'spentAt': spentAt.toIso8601String(),
      'pleaMemo': pleaMemo,
    };
  }
}
