import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/dashboard_controller.dart';
import '../models/bank_notification.dart';
import '../models/expense.dart';
import '../services/bank_notification_service.dart';
import '../services/local_storage_service.dart';
import '../utils/formatters.dart';
import '../widgets/app_bottom_nav_bar.dart';
import '../widgets/bank_expense_confirm_dialog.dart';
import '../widgets/waste_trial_dialog.dart';
import 'dashboard_screen.dart';
import 'judge_review_screen.dart';
import 'monthly_settlement_screen.dart';
import 'reward_screen.dart';
import 'settings_screen.dart';
import 'waste_court_screen.dart';

/// Root navigation shell hosting the four bottom tabs and shared controller.
class MainNavigationScreen extends StatefulWidget {
  /// Creates a [MainNavigationScreen] initialized with [initialFixedIncome],
  /// [initialFixedExpense], and optional persisted [initialExpenses].
  const MainNavigationScreen({
    super.key,
    this.initialFixedIncome = 1000000,
    this.initialFixedExpense = 300000,
    this.initialExpenses = const [],
    this.storageService,
    this.bankNotificationService,
  });

  /// Initial monthly fixed income in won.
  final int initialFixedIncome;

  /// Initial monthly fixed expense in won.
  final int initialFixedExpense;

  /// Initial expense records restored from local storage.
  final List<Expense> initialExpenses;

  /// Optional persistence service used to save budget and expense updates.
  final LocalStorageService? storageService;

  /// Optional injected service for listening to bank notifications.
  final BankNotificationService? bankNotificationService;

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen>
    with WidgetsBindingObserver {
  late final DashboardController _controller = DashboardController(
    totalBudget: widget.initialFixedIncome,
    savingsGoal: widget.initialFixedExpense,
    initialExpenses: widget.initialExpenses,
    storageService: widget.storageService,
  );
  late final BankNotificationService _bankNotificationService =
      widget.bankNotificationService ?? BankNotificationService();
  late final bool _ownsNotificationService =
      widget.bankNotificationService == null;

  final List<ParsedBankExpense> _pendingBankExpenses = [];
  StreamSubscription<ParsedBankExpense>? _bankSubscription;
  bool _isHandlingBankQueue = false;

  final GlobalKey<NavigatorState> _homeNavigatorKey =
      GlobalKey<NavigatorState>();
  final GlobalKey<NavigatorState> _statsNavigatorKey =
      GlobalKey<NavigatorState>();

  int _currentIndex = 0;
  bool _canPopHome = false;
  bool _canPopStats = false;

  late final _TabRouteObserver _homeObserver = _TabRouteObserver(
    onCanPopChanged: (canPop) {
      if (!mounted || _canPopHome == canPop) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _canPopHome != canPop) {
          setState(() => _canPopHome = canPop);
        }
      });
    },
  );

  late final _TabRouteObserver _statsObserver = _TabRouteObserver(
    onCanPopChanged: (canPop) {
      if (!mounted || _canPopStats == canPop) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _canPopStats != canPop) {
          setState(() => _canPopStats = canPop);
        }
      });
    },
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bankSubscription = _bankNotificationService.expenseStream.listen(
      _enqueueBankExpense,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initializeBankNotifications());
    });
  }

  Future<void> _initializeBankNotifications() async {
    await _bankNotificationService.start();
    await _syncNativeConfirmedExpenses();
  }

  Future<void> _syncNativeConfirmedExpenses() async {
    final imported = await _bankNotificationService.drainConfirmedExpenses();
    if (!mounted || imported.isEmpty) return;
    _controller.addExpenses(imported);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('백그라운드 팝업에서 저장한 지출 ${imported.length}건을 불러왔습니다.'),
        ),
      );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_bankNotificationService.drainPendingExpenses());
      unawaited(_syncNativeConfirmedExpenses());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_bankSubscription?.cancel());
    if (_ownsNotificationService) {
      unawaited(_bankNotificationService.dispose());
    }
    _controller.dispose();
    super.dispose();
  }

  void _enqueueBankExpense(ParsedBankExpense expense) {
    if (!mounted) return;
    _pendingBankExpenses.add(expense);
    if (!_isHandlingBankQueue) {
      unawaited(_processPendingBankExpenses());
    }
  }

  Future<void> _processPendingBankExpenses() async {
    _isHandlingBankQueue = true;
    try {
      while (mounted && _pendingBankExpenses.isNotEmpty) {
        final next = _pendingBankExpenses.removeAt(0);
        final confirmation = await showDialog<BankExpenseConfirmation>(
          context: context,
          barrierDismissible: false,
          builder: (_) => BankExpenseConfirmDialog(expense: next),
        );

        if (!mounted || confirmation == null) continue;

        var pleaMemo = '';
        if (confirmation.type == ExpenseType.wasted) {
          unawaited(HapticFeedback.heavyImpact());

          final plea = await showDialog<String>(
            context: context,
            barrierDismissible: false,
            builder: (_) => const WasteTrialDialog(),
          );
          if (!mounted) return;
          if (plea == null || plea.trim().isEmpty) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(
                  content: Text('낭비 지출은 한 줄 변명을 작성해야 저장할 수 있습니다.'),
                ),
              );
            continue;
          }
          pleaMemo = plea.trim();
        }

        _controller.addExpense(
          amount: next.amount,
          memo: confirmation.memo,
          type: confirmation.type,
          pleaMemo: pleaMemo,
        );

        final totalWastedCount = _controller.wastedExpenses.length;
        if (confirmation.type == ExpenseType.wasted &&
            totalWastedCount > 0 &&
            totalWastedCount % 5 == 0) {
          final reviewBatch = _controller.wastedExpenses
              .take(5)
              .toList()
              .reversed
              .toList();
          final enterCourt = await Navigator.of(context, rootNavigator: true)
              .push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => JudgeReviewScreen(
                    wastedExpenses: reviewBatch,
                    totalWastedCount: totalWastedCount,
                  ),
                ),
              );
          if (!mounted) return;
          if (enterCourt == true) {
            setState(() => _currentIndex = 0);
            _homeNavigatorKey.currentState?.push(
              MaterialPageRoute<void>(
                builder: (_) => WasteCourtScreen(controller: _controller),
              ),
            );
          }
          continue;
        }

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('은행 알림 지출(${formatWon(next.amount)})을 등록했습니다.'),
            ),
          );
      }
    } finally {
      _isHandlingBankQueue = false;
    }
  }

  NavigatorState? get _activeNestedNavigator {
    if (_currentIndex == 0) return _homeNavigatorKey.currentState;
    if (_currentIndex == 1) return _statsNavigatorKey.currentState;
    return null;
  }

  bool get _canPopActiveTab {
    if (_currentIndex == 0) return _canPopHome;
    if (_currentIndex == 1) return _canPopStats;
    return false;
  }

  void _selectTab(int index) {
    if (index == _currentIndex) {
      _activeNestedNavigator?.popUntil((route) => route.isFirst);
      return;
    }
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return NavigatorPopHandler<void>(
      enabled: _canPopActiveTab,
      onPopWithResult: (_) {
        _activeNestedNavigator?.maybePop();
      },
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: [
            Navigator(
              key: _homeNavigatorKey,
              observers: [_homeObserver],
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => DashboardScreen(controller: _controller),
              ),
            ),
            Navigator(
              key: _statsNavigatorKey,
              observers: [_statsObserver],
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => MonthlySettlementScreen(
                  controller: _controller,
                  onOpenRewards: () => _selectTab(2),
                ),
              ),
            ),
            RewardScreen(controller: _controller),
            SettingsScreen(
              controller: _controller,
              bankNotificationService: _bankNotificationService,
            ),
          ],
        ),
        bottomNavigationBar: AppBottomNavBar(
          currentIndex: _currentIndex,
          onTap: _selectTab,
        ),
      ),
    );
  }
}

class _TabRouteObserver extends NavigatorObserver {
  _TabRouteObserver({required this.onCanPopChanged});

  final ValueChanged<bool> onCanPopChanged;

  void _notify() {
    onCanPopChanged(navigator?.canPop() ?? false);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _notify();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _notify();

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _notify();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _notify();
}
