import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/expense.dart';

/// Snapshot of persisted budget configuration and expense records.
class StoredAppData {
  /// Creates a [StoredAppData] snapshot.
  const StoredAppData({
    required this.hasBudgetSetup,
    required this.totalBudget,
    required this.savingsGoal,
    required this.resetDay,
    required this.lastResetCycleStart,
    required this.expenses,
  });

  /// Creates default values used when no local data has been saved yet.
  const StoredAppData.defaults()
    : hasBudgetSetup = false,
      totalBudget = LocalStorageService.defaultTotalBudget,
      savingsGoal = LocalStorageService.defaultSavingsGoal,
      resetDay = LocalStorageService.defaultResetDay,
      lastResetCycleStart = null,
      expenses = const [];

  /// Whether the user has already completed initial budget setup.
  final bool hasBudgetSetup;

  /// Persisted monthly fixed income in Korean won.
  final int totalBudget;

  /// Persisted monthly fixed expense in Korean won.
  final int savingsGoal;

  /// Day of the month (`1..31`) on which monthly expenses reset.
  final int resetDay;

  /// Start date of the active billing cycle for which expenses belong.
  final DateTime? lastResetCycleStart;

  /// Persisted expense records ordered newest first.
  final List<Expense> expenses;
}

/// Persists budget configuration and expense records as JSON in
/// [SharedPreferences].
class LocalStorageService {
  /// Creates a [LocalStorageService].
  ///
  /// An optional [preferencesProvider] can be injected for testing.
  LocalStorageService({
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  /// Default monthly fixed income when no saved budget exists.
  static const int defaultTotalBudget = 1000000;

  /// Default monthly fixed expense when no saved budget exists.
  static const int defaultSavingsGoal = 300000;

  /// Default monthly reset day (`1..31`) when none has been configured.
  static const int defaultResetDay = 1;

  static const String _budgetKey = 'spendable_money_budget_v1';
  static const String _expensesKey = 'spendable_money_expenses_v1';

  final Future<SharedPreferences> Function() _preferencesProvider;
  Future<void> _writeQueue = Future<void>.value();

  Future<SharedPreferences?> _getPreferences() async {
    try {
      return await _preferencesProvider();
    } on MissingPluginException catch (error) {
      debugPrint('SharedPreferences unavailable: $error');
      return null;
    } on PlatformException catch (error) {
      debugPrint('SharedPreferences platform error: $error');
      return null;
    }
  }

  /// Loads saved budget and expense data from local storage.
  ///
  /// Falls back to [StoredAppData.defaults] if nothing has been saved or if
  /// stored JSON cannot be parsed.
  Future<StoredAppData> loadAppData() async {
    final prefs = await _getPreferences();
    if (prefs == null) return const StoredAppData.defaults();

    final budget = _readBudget(prefs);
    final expenses = _readExpenses(prefs);

    return StoredAppData(
      hasBudgetSetup: budget.hasBudgetSetup,
      totalBudget: budget.totalBudget,
      savingsGoal: budget.savingsGoal,
      resetDay: budget.resetDay,
      lastResetCycleStart: budget.lastResetCycleStart,
      expenses: expenses,
    );
  }

  ({
    bool hasBudgetSetup,
    int totalBudget,
    int savingsGoal,
    int resetDay,
    DateTime? lastResetCycleStart,
  })
  _readBudget(SharedPreferences prefs) {
    try {
      final rawJson = prefs.getString(_budgetKey);
      if (rawJson == null || rawJson.trim().isEmpty) {
        return (
          hasBudgetSetup: false,
          totalBudget: defaultTotalBudget,
          savingsGoal: defaultSavingsGoal,
          resetDay: defaultResetDay,
          lastResetCycleStart: null,
        );
      }

      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        return (
          hasBudgetSetup: false,
          totalBudget: defaultTotalBudget,
          savingsGoal: defaultSavingsGoal,
          resetDay: defaultResetDay,
          lastResetCycleStart: null,
        );
      }

      final rawIncome = decoded['totalBudget'];
      final rawExpense = decoded['savingsGoal'];
      final income = rawIncome is num ? rawIncome.toInt() : null;
      final expense = rawExpense is num ? rawExpense.toInt() : null;
      final isConfigured = decoded['isConfigured'] == true;
      final rawResetDay = decoded['resetDay'];
      final parsedResetDay = rawResetDay is num ? rawResetDay.toInt() : null;
      final resetDay =
          (parsedResetDay != null &&
              parsedResetDay >= 1 &&
              parsedResetDay <= 31)
          ? parsedResetDay
          : defaultResetDay;
      final rawCycleStart = decoded['lastResetCycleStart'];
      final lastResetCycleStart = rawCycleStart is String
          ? DateTime.tryParse(rawCycleStart)
          : null;

      if (income == null || income <= 0 || expense == null || expense < 0) {
        return (
          hasBudgetSetup: false,
          totalBudget: defaultTotalBudget,
          savingsGoal: defaultSavingsGoal,
          resetDay: defaultResetDay,
          lastResetCycleStart: null,
        );
      }

      return (
        hasBudgetSetup: isConfigured,
        totalBudget: income,
        savingsGoal: expense,
        resetDay: resetDay,
        lastResetCycleStart: lastResetCycleStart,
      );
    } on Object catch (error) {
      debugPrint('Failed to decode saved budget: $error');
      return (
        hasBudgetSetup: false,
        totalBudget: defaultTotalBudget,
        savingsGoal: defaultSavingsGoal,
        resetDay: defaultResetDay,
        lastResetCycleStart: null,
      );
    }
  }

  List<Expense> _readExpenses(SharedPreferences prefs) {
    try {
      final rawJson = prefs.getString(_expensesKey);
      if (rawJson == null || rawJson.trim().isEmpty) return const [];

      final decoded = jsonDecode(rawJson);
      if (decoded is! List<dynamic>) return const [];

      final loaded = <Expense>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        try {
          loaded.add(Expense.fromJson(Map<String, dynamic>.from(item)));
        } on Object catch (error) {
          debugPrint('Skipping malformed expense record: $error');
        }
      }
      return loaded;
    } on Object catch (error) {
      debugPrint('Failed to decode saved expenses: $error');
      return const [];
    }
  }

  Future<bool> _enqueueWrite(Future<bool> Function() action) {
    final completer = Completer<bool>();
    _writeQueue = _writeQueue.then((_) async {
      try {
        final succeeded = await action();
        completer.complete(succeeded);
      } on Object catch (error) {
        debugPrint('Local storage write error: $error');
        completer.complete(false);
      }
    });
    return completer.future;
  }

  /// Saves the monthly fixed income ([totalBudget]), fixed expense
  /// ([savingsGoal]), [resetDay], and optional [lastResetCycleStart] as JSON
  /// in [SharedPreferences].
  Future<bool> saveBudget({
    required int totalBudget,
    required int savingsGoal,
    int resetDay = defaultResetDay,
    DateTime? lastResetCycleStart,
  }) {
    final normalizedResetDay = resetDay.clamp(1, 31);
    return _enqueueWrite(() async {
      final prefs = await _getPreferences();
      if (prefs == null) return false;

      final payload = jsonEncode(<String, dynamic>{
        'isConfigured': true,
        'totalBudget': totalBudget,
        'savingsGoal': savingsGoal,
        'resetDay': normalizedResetDay,
        'lastResetCycleStart': lastResetCycleStart?.toIso8601String(),
      });
      return prefs.setString(_budgetKey, payload);
    });
  }

  /// Saves the full list of [expenses] as a JSON array in [SharedPreferences].
  Future<bool> saveExpenses(List<Expense> expenses) {
    final snapshot = List<Expense>.from(expenses);
    return _enqueueWrite(() async {
      final prefs = await _getPreferences();
      if (prefs == null) return false;

      final payload = jsonEncode(
        snapshot.map((expense) => expense.toJson()).toList(),
      );
      return prefs.setString(_expensesKey, payload);
    });
  }

  /// Waits for all queued write operations to finish.
  Future<void> flush() => _writeQueue;
}
