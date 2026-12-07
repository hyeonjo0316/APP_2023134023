import 'package:flutter/material.dart';

import 'screens/fixed_budget_setup_screen.dart';
import 'widgets/mobile_portrait_frame.dart';

/// Root widget configuring the theme and initial route for Spendable Money.
class SpendableMoneyApp extends StatelessWidget {
  /// Creates a [SpendableMoneyApp].
  const SpendableMoneyApp({super.key});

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
      home: const FixedBudgetSetupScreen(),
    );
  }
}
