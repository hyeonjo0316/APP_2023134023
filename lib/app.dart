import 'package:flutter/material.dart';

import 'screens/dashboard_screen.dart';

/// Root widget that configures [MaterialApp] and the global theme.
class SpendableMoneyApp extends StatelessWidget {
  const SpendableMoneyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '쓸 수 있는 돈',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7B72EF),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF3F3FF),
        fontFamily: 'Roboto',
      ),
      home: const DashboardScreen(),
    );
  }
}
