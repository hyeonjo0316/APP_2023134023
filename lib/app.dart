import 'package:flutter/material.dart';

import 'screens/main_navigation_screen.dart';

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
      home: const MainNavigationScreen(),
    );
  }
}
