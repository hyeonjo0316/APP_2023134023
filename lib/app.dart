import 'package:flutter/material.dart';

import 'controllers/dashboard_controller.dart';
import 'screens/fixed_budget_setup_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'services/local_storage_service.dart';
import 'widgets/mobile_portrait_frame.dart';

/// Root widget configuring the theme and initial route for Spendable Money.
class SpendableMoneyApp extends StatelessWidget {
  /// Creates a [SpendableMoneyApp].
  const SpendableMoneyApp({super.key, this.storageService, this.nowProvider});

  /// Optional persistence service override, primarily used in tests.
  final LocalStorageService? storageService;

  /// Optional clock override passed to [MainNavigationScreen] for tests.
  final DateTime Function()? nowProvider;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '쓸 수 있는 돈',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5267D8),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F6FA),
        fontFamily: 'Roboto',
      ),
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        return MobilePortraitFrame(child: child);
      },
      home: _StartupGate(
        storageService: storageService,
        nowProvider: nowProvider,
      ),
    );
  }
}

class _StartupGate extends StatefulWidget {
  const _StartupGate({this.storageService, this.nowProvider});

  final LocalStorageService? storageService;
  final DateTime Function()? nowProvider;

  @override
  State<_StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<_StartupGate> {
  late final LocalStorageService _storageService =
      widget.storageService ?? LocalStorageService();
  late final Future<StoredAppData> _loadFuture = _storageService.loadAppData();

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  Future<void> _handleInitialSetupCompleted(
    int fixedIncome,
    int fixedExpense,
    int resetDay,
  ) async {
    final cycleStart = DashboardController.cycleStartFor(_now(), resetDay);
    await _storageService.saveBudget(
      totalBudget: fixedIncome,
      savingsGoal: fixedExpense,
      resetDay: resetDay,
      lastResetCycleStart: cycleStart,
    );
    if (!mounted) return;

    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => MainNavigationScreen(
          initialFixedIncome: fixedIncome,
          initialFixedExpense: fixedExpense,
          initialResetDay: resetDay,
          initialLastResetCycleStart: cycleStart,
          storageService: _storageService,
          nowProvider: widget.nowProvider,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<StoredAppData>(
      future: _loadFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF5267D8)),
            ),
          );
        }

        final data = snapshot.data ?? const StoredAppData.defaults();
        if (data.hasBudgetSetup) {
          return MainNavigationScreen(
            initialFixedIncome: data.totalBudget,
            initialFixedExpense: data.savingsGoal,
            initialResetDay: data.resetDay,
            initialLastResetCycleStart: data.lastResetCycleStart,
            initialExpenses: data.expenses,
            storageService: _storageService,
            nowProvider: widget.nowProvider,
          );
        }

        return FixedBudgetSetupScreen(
          initialResetDay: data.resetDay,
          initialExpenses: data.expenses,
          onInitialSetupCompleted: _handleInitialSetupCompleted,
        );
      },
    );
  }
}
