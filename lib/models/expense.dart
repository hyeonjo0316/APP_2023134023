/// Classification for a recorded expense item.
enum ExpenseType {
  /// Necessary spending that fits within planned living costs.
  essential,

  /// Impulse or regrettable spending subject to a waste trial.
  wasted,
}

/// An immutable expense record stored in memory for the current session.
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
}
