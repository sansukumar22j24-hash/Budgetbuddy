import 'package:material_ui/material_ui.dart';

/// Top-level tabs for the SpendWise authenticated bottom navigation shell.
enum AppTab {
  home(
    label: 'Home',
    tooltip: 'Home – Weekly budget dashboard',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
  ),
  transactions(
    label: 'Transactions',
    tooltip: 'Transactions – Expense and income history',
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long_rounded,
  ),
  analytics(
    label: 'Analytics',
    tooltip: 'Analytics – Spending charts and reports',
    icon: Icons.bar_chart_outlined,
    selectedIcon: Icons.bar_chart_rounded,
  ),
  goals(
    label: 'Goals',
    tooltip: 'Goals – Savings goals and achievements',
    icon: Icons.savings_outlined,
    selectedIcon: Icons.savings_rounded,
  ),
  profile(
    label: 'Profile',
    tooltip: 'Profile – User profile and settings',
    icon: Icons.person_outline_rounded,
    selectedIcon: Icons.person_rounded,
  );

  const AppTab({
    required this.label,
    required this.tooltip,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final String tooltip;
  final IconData icon;
  final IconData selectedIcon;

  Key get navKey => Key('bottom_nav_$name');
}
