/// The nature of a recorded expense.
enum ExpenseType { essential, wasted }

/// A single recorded expense entry.
class Expense {
  Expense({
    required this.amount,
    required this.memo,
    required this.type,
    required this.spentAt,
    this.pleaMemo = '',
  });

  final int amount;
  final String memo;
  final ExpenseType type;
  final DateTime spentAt;
  final String pleaMemo;
}
