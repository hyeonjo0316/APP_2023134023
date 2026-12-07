import 'package:flutter/foundation.dart';

import '../models/expense.dart';

/// Manages budget metrics and in-memory expense records for the dashboard.
class DashboardController extends ChangeNotifier {
  /// Creates a [DashboardController] with sample default budget values.
  DashboardController({
    this._totalBudget = 1000000,
    this._savingsGoal = 300000,
  });

  int _totalBudget;
  int _savingsGoal;

  /// Monthly total budget (fixed income) in won for the current session.
  int get totalBudget => _totalBudget;

  /// Monthly fixed expenses (previously savings goal) excluded from spendable
  /// money in won.
  int get savingsGoal => _savingsGoal;

  /// Updates the session fixed income and fixed expense amounts and notifies
  /// listeners.
  void updateFixedBudget({
    required int fixedIncome,
    required int fixedExpense,
  }) {
    _totalBudget = fixedIncome;
    _savingsGoal = fixedExpense;
    notifyListeners();
  }

  final List<Expense> _expenses = [];

  /// Unmodifiable list of recorded expenses, ordered newest first.
  List<Expense> get expenses => List.unmodifiable(_expenses);

  /// Unmodifiable list of [ExpenseType.wasted] expenses, ordered newest first.
  List<Expense> get wastedExpenses => List.unmodifiable(
    _expenses.where((expense) => expense.type == ExpenseType.wasted),
  );

  /// Initial amount available to spend after subtracting [savingsGoal].
  int get initialSpendableMoney => totalBudget - savingsGoal;

  /// Sum of all recorded expense amounts.
  int get totalSpent =>
      _expenses.fold(0, (total, expense) => total + expense.amount);

  /// Ratio of [totalSpent] to [initialSpendableMoney], clamped to `0.0..1.0`.
  double get usageRatio => initialSpendableMoney <= 0
      ? 0.0
      : (totalSpent / initialSpendableMoney).clamp(0.0, 1.0);

  /// Remaining spendable money after subtracting [totalSpent].
  int get remainingMoney => initialSpendableMoney - totalSpent;

  /// Whether spending has exceeded [initialSpendableMoney].
  bool get isOverBudget => remainingMoney < 0;

  /// Total amount of all [ExpenseType.wasted] expenses in the session.
  int get totalWastedMoney =>
      wastedExpenses.fold(0, (total, expense) => total + expense.amount);

  /// Total amount of [ExpenseType.wasted] expenses recorded today.
  int get todayWastedMoney {
    final now = DateTime.now();
    return _expenses
        .where(
          (expense) =>
              expense.type == ExpenseType.wasted &&
              expense.spentAt.year == now.year &&
              expense.spentAt.month == now.month &&
              expense.spentAt.day == now.day,
        )
        .fold(0, (total, expense) => total + expense.amount);
  }

  /// Parses [rawText] into a positive integer amount, or returns `null` if
  /// invalid or non-positive.
  int? parsePositiveAmount(String rawText) {
    final parsed = int.tryParse(rawText.replaceAll(',', '').trim());
    if (parsed == null || parsed <= 0) return null;
    return parsed;
  }

  /// Adds a new [Expense] to the top of [expenses] and notifies listeners.
  void addExpense({
    required int amount,
    required String memo,
    required ExpenseType type,
    String pleaMemo = '',
  }) {
    _expenses.insert(
      0,
      Expense(
        amount: amount,
        memo: memo.trim(),
        type: type,
        spentAt: DateTime.now(),
        pleaMemo: pleaMemo.trim(),
      ),
    );
    notifyListeners();
  }

  /// Removes all recorded expenses from memory and notifies listeners.
  void clearExpenses() {
    if (_expenses.isEmpty) return;
    _expenses.clear();
    notifyListeners();
  }
}
