import 'package:flutter/material.dart';

/// Metadata describing a single destination in [AppBottomNavBar].
class AppNavDestination {
  /// Creates an [AppNavDestination] with its [label], [icon], and
  /// [activeIcon].
  const AppNavDestination({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  /// Short label displayed below the icon.
  final String label;

  /// Icon shown when the tab is inactive.
  final IconData icon;

  /// Icon shown when the tab is selected.
  final IconData activeIcon;
}

/// Custom bottom navigation bar styled with an active purple underline indicator.
class AppBottomNavBar extends StatelessWidget {
  /// Creates an [AppBottomNavBar] highlighting [currentIndex].
  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.destinations = defaultDestinations,
  });

  /// Default four-tab navigation destinations (`홈`, `통계`, `리워드`, `설정`).
  static const List<AppNavDestination> defaultDestinations = [
    AppNavDestination(
      label: '홈',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    AppNavDestination(
      label: '통계',
      icon: Icons.bar_chart_rounded,
      activeIcon: Icons.bar_chart_rounded,
    ),
    AppNavDestination(
      label: '리워드',
      icon: Icons.emoji_events_outlined,
      activeIcon: Icons.emoji_events_rounded,
    ),
    AppNavDestination(
      label: '설정',
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
    ),
  ];

  /// Index of the currently selected destination.
  final int currentIndex;

  /// Called when the user taps a destination at the given index.
  final ValueChanged<int> onTap;

  /// Destinations rendered across the navigation bar.
  final List<AppNavDestination> destinations;

  static const Color _activeColor = Color(0xFF5267D8);
  static const Color _inactiveColor = Color(0xFF7E8596);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: Color(0xFFECEEF4))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: _NavBarItem(
                    destination: destinations[i],
                    selected: i == currentIndex,
                    activeColor: _activeColor,
                    inactiveColor: _inactiveColor,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
    required this.destination,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  final AppNavDestination destination;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? activeColor : inactiveColor;

    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            selected ? destination.activeIcon : destination.icon,
            color: color,
            size: 24,
          ),
          const SizedBox(height: 3),
          Text(
            destination.label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: selected ? 24 : 0,
            height: 3,
            decoration: BoxDecoration(
              color: activeColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
