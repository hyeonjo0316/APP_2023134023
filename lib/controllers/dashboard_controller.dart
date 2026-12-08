import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/expense.dart';
import '../services/local_storage_service.dart';

/// Manages budget metrics and locally persisted expense records for the
/// dashboard.
class DashboardController extends ChangeNotifier {
  /// Creates a [DashboardController] with optional initial values and a
  /// [LocalStorageService] for automatic persistence.
  DashboardController({
    this._totalBudget = LocalStorageService.defaultTotalBudget,
    this._savingsGoal = LocalStorageService.defaultSavingsGoal,
    List<Expense> initialExpenses = const [],
    this._storageService,
  }) : _expenses = List<Expense>.from(initialExpenses);

  final LocalStorageService? _storageService;
  int _totalBudget;
  int _savingsGoal;

  /// Monthly total budget (fixed income) in won.
  int get totalBudget => _totalBudget;

  /// Monthly fixed expenses excluded from spendable money in won.
  int get savingsGoal => _savingsGoal;

  /// Updates the monthly fixed income and fixed expense amounts, notifies
  /// listeners, and persists the change to local storage.
  void updateFixedBudget({
    required int fixedIncome,
    required int fixedExpense,
  }) {
    _totalBudget = fixedIncome;
    _savingsGoal = fixedExpense;
    notifyListeners();
    final storage = _storageService;
    if (storage != null) {
      unawaited(
        storage.saveBudget(
          totalBudget: _totalBudget,
          savingsGoal: _savingsGoal,
        ),
      );
    }
  }

  final List<Expense> _expenses;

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

  /// Adds a new [Expense] to the top of [expenses], notifies listeners, and
  /// persists the updated list to local storage.
  void addExpense({
    required int amount,
    required String memo,
    required ExpenseType type,
    String pleaMemo = '',
    DateTime? spentAt,
  }) {
    _expenses.insert(
      0,
      Expense(
        amount: amount,
        memo: memo.trim(),
        type: type,
        spentAt: spentAt ?? DateTime.now(),
        pleaMemo: pleaMemo.trim(),
      ),
    );
    notifyListeners();
    final storage = _storageService;
    if (storage != null) {
      unawaited(storage.saveExpenses(_expenses));
    }
  }

  /// Imports multiple externally confirmed [newExpenses], sorts newest first,
  /// notifies listeners, and persists the updated list to local storage.
  void addExpenses(List<Expense> newExpenses) {
    if (newExpenses.isEmpty) return;
    _expenses.insertAll(0, newExpenses);
    _expenses.sort((a, b) => b.spentAt.compareTo(a.spentAt));
    notifyListeners();
    final storage = _storageService;
    if (storage != null) {
      unawaited(storage.saveExpenses(_expenses));
    }
  }

  /// Removes all recorded expenses, notifies listeners, and persists the
  /// cleared list to local storage.
  void clearExpenses() {
    if (_expenses.isEmpty) return;
    _expenses.clear();
    notifyListeners();
    final storage = _storageService;
    if (storage != null) {
      unawaited(storage.saveExpenses(_expenses));
    }
  }

  /// Waits for any pending local storage writes to complete.
  Future<void> flushStorage() async {
    await _storageService?.flush();
  }
}
