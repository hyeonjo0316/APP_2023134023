import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/expense.dart';
import '../services/local_storage_service.dart';

/// Manages budget metrics, monthly reset cycles, and locally persisted expense
/// records for the dashboard.
class DashboardController extends ChangeNotifier {
  /// Creates a [DashboardController] with optional initial values, reset-day
  /// configuration, and a [LocalStorageService] for automatic persistence.
  DashboardController({
    this._totalBudget = LocalStorageService.defaultTotalBudget,
    this._savingsGoal = LocalStorageService.defaultSavingsGoal,
    int resetDay = LocalStorageService.defaultResetDay,
    this._lastResetCycleStart,
    List<Expense> initialExpenses = const [],
    this._storageService,
    DateTime Function()? nowProvider,
  }) : _resetDay = resetDay.clamp(1, 31),
       _expenses = List<Expense>.from(initialExpenses),
       _nowProvider = nowProvider ?? DateTime.now;

  final LocalStorageService? _storageService;
  final DateTime Function() _nowProvider;
  int _totalBudget;
  int _savingsGoal;
  int _resetDay;
  DateTime? _lastResetCycleStart;

  /// Computes the start date of the monthly billing cycle containing [date]
  /// for the given [resetDay] (`1..31`), clamping to short months such as
  /// February.
  static DateTime cycleStartFor(DateTime date, int resetDay) {
    final normalizedDay = resetDay.clamp(1, 31);
    final thisMonthLastDay = DateTime(date.year, date.month + 1, 0).day;
    final effectiveThisMonthDay = normalizedDay.clamp(1, thisMonthLastDay);

    if (date.day >= effectiveThisMonthDay) {
      return DateTime(date.year, date.month, effectiveThisMonthDay);
    }

    final previousMonth = DateTime(date.year, date.month - 1, 1);
    final previousMonthLastDay = DateTime(
      previousMonth.year,
      previousMonth.month + 1,
      0,
    ).day;
    final effectivePreviousDay = normalizedDay.clamp(1, previousMonthLastDay);
    return DateTime(
      previousMonth.year,
      previousMonth.month,
      effectivePreviousDay,
    );
  }

  /// Monthly total budget (fixed income) in won.
  int get totalBudget => _totalBudget;

  /// Monthly fixed expenses excluded from spendable money in won.
  int get savingsGoal => _savingsGoal;

  /// Day of the month (`1..31`) on which monthly expenses automatically reset.
  int get resetDay => _resetDay;

  /// Start date of the active monthly cycle based on current time.
  DateTime get currentCycleStart => cycleStartFor(_nowProvider(), _resetDay);

  /// Start date of the last persisted cycle, if initialized.
  DateTime? get lastResetCycleStart => _lastResetCycleStart;

  /// Updates the monthly fixed income, fixed expense, and optional [resetDay],
  /// notifies listeners, and persists the change to local storage.
  void updateFixedBudget({
    required int fixedIncome,
    required int fixedExpense,
    int? resetDay,
  }) {
    _totalBudget = fixedIncome;
    _savingsGoal = fixedExpense;
    if (resetDay != null) {
      _resetDay = resetDay.clamp(1, 31);
      _lastResetCycleStart = currentCycleStart;
    } else {
      _lastResetCycleStart ??= currentCycleStart;
    }
    notifyListeners();
    _persistBudget();
  }

  /// Updates the monthly reset day (`1..31`) while anchoring the current
  /// cycle to avoid unexpectedly clearing today's active expenses.
  void updateResetDay(int newResetDay) {
    final normalized = newResetDay.clamp(1, 31);
    if (_resetDay == normalized && _lastResetCycleStart != null) return;
    _resetDay = normalized;
    _lastResetCycleStart = currentCycleStart;
    notifyListeners();
    _persistBudget();
  }

  /// Checks whether the monthly [resetDay] boundary has passed since
  /// [_lastResetCycleStart] and, if so, clears recorded expenses so spendable
  /// money and today's wasted money reset while preserving fixed budget values.
  ///
  /// Returns `true` if a monthly reset occurred.
  bool checkMonthlyReset({bool notify = true}) {
    final activeCycle = currentCycleStart;
    final recordedCycle = _lastResetCycleStart;

    if (recordedCycle == null) {
      final hasExpiredExpenses =
          _expenses.isNotEmpty && _expenses.first.spentAt.isBefore(activeCycle);
      _lastResetCycleStart = activeCycle;
      if (hasExpiredExpenses) {
        _expenses.clear();
        _persistBudget();
        _persistExpenses();
        if (notify) notifyListeners();
        return true;
      }
      _persistBudget();
      return false;
    }

    final normalizedRecorded = DateTime(
      recordedCycle.year,
      recordedCycle.month,
      recordedCycle.day,
    );
    if (!activeCycle.isAfter(normalizedRecorded)) {
      return false;
    }

    _expenses.clear();
    _lastResetCycleStart = activeCycle;
    _persistBudget();
    _persistExpenses();
    if (notify) notifyListeners();
    return true;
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

  /// Total amount of all [ExpenseType.wasted] expenses in the current cycle.
  int get totalWastedMoney =>
      wastedExpenses.fold(0, (total, expense) => total + expense.amount);

  /// Total amount of [ExpenseType.wasted] expenses recorded today.
  int get todayWastedMoney {
    final now = _nowProvider();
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
    checkMonthlyReset(notify: false);
    _expenses.insert(
      0,
      Expense(
        amount: amount,
        memo: memo.trim(),
        type: type,
        spentAt: spentAt ?? _nowProvider(),
        pleaMemo: pleaMemo.trim(),
      ),
    );
    notifyListeners();
    _persistExpenses();
  }

  /// Imports multiple externally confirmed [newExpenses], sorts newest first,
  /// notifies listeners, and persists the updated list to local storage.
  void addExpenses(List<Expense> newExpenses) {
    if (newExpenses.isEmpty) return;
    checkMonthlyReset(notify: false);
    final cycleStart = currentCycleStart;
    final currentCycleExpenses = newExpenses
        .where((expense) => !expense.spentAt.isBefore(cycleStart))
        .toList();
    if (currentCycleExpenses.isEmpty) return;

    _expenses.insertAll(0, currentCycleExpenses);
    _expenses.sort((a, b) => b.spentAt.compareTo(a.spentAt));
    notifyListeners();
    _persistExpenses();
  }

  /// Removes all recorded expenses, notifies listeners, and persists the
  /// cleared list to local storage.
  void clearExpenses() {
    if (_expenses.isEmpty) return;
    _expenses.clear();
    notifyListeners();
    _persistExpenses();
  }

  void _persistBudget() {
    final storage = _storageService;
    if (storage == null) return;
    unawaited(
      storage.saveBudget(
        totalBudget: _totalBudget,
        savingsGoal: _savingsGoal,
        resetDay: _resetDay,
        lastResetCycleStart: _lastResetCycleStart,
      ),
    );
  }

  void _persistExpenses() {
    final storage = _storageService;
    if (storage == null) return;
    unawaited(storage.saveExpenses(_expenses));
  }

  /// Waits for any pending local storage writes to complete.
  Future<void> flushStorage() async {
    await _storageService?.flush();
  }
}
