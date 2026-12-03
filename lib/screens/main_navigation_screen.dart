import 'package:flutter/material.dart';

import '../controllers/dashboard_controller.dart';
import '../widgets/app_bottom_nav_bar.dart';
import 'dashboard_screen.dart';
import 'monthly_settlement_screen.dart';
import 'reward_screen.dart';
import 'settings_screen.dart';

/// Root navigation shell hosting the four bottom tabs and shared controller.
class MainNavigationScreen extends StatefulWidget {
  /// Creates a [MainNavigationScreen].
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  final DashboardController _controller = DashboardController();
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
  void dispose() {
    _controller.dispose();
    super.dispose();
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
            SettingsScreen(controller: _controller),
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
