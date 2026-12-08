import 'package:flutter/material.dart';

import 'screens/fixed_budget_setup_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'services/local_storage_service.dart';
import 'widgets/mobile_portrait_frame.dart';

/// Root widget configuring the theme and initial route for Spendable Money.
class SpendableMoneyApp extends StatelessWidget {
  /// Creates a [SpendableMoneyApp].
  const SpendableMoneyApp({super.key, this.storageService});

  /// Optional persistence service override, primarily used in tests.
  final LocalStorageService? storageService;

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
      home: _StartupGate(storageService: storageService),
    );
  }
}

class _StartupGate extends StatefulWidget {
  const _StartupGate({this.storageService});

  final LocalStorageService? storageService;

  @override
  State<_StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<_StartupGate> {
  late final LocalStorageService _storageService =
      widget.storageService ?? LocalStorageService();
  late final Future<StoredAppData> _loadFuture = _storageService.loadAppData();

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
            initialExpenses: data.expenses,
            storageService: _storageService,
          );
        }

        return FixedBudgetSetupScreen(
          storageService: _storageService,
          initialExpenses: data.expenses,
        );
      },
    );
  }
}
