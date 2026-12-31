import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../analytics/presentation/analytics_tab_screen.dart';
import '../../auth/models/auth_models.dart';
import '../../dashboard/presentation/home_tab_screen.dart';
import '../../expenses/presentation/transactions_tab_screen.dart';
import '../../profile/presentation/profile_tab_screen.dart';
import '../../savings_goals/presentation/goals_tab_screen.dart';
import '../controllers/navigation_controller.dart';
import '../models/app_tab.dart';
import '../widgets/add_expense_fab.dart';
import '../widgets/add_expense_sheet.dart';
import '../widgets/spendwise_bottom_nav_bar.dart';

/// Main authenticated application shell hosting all five persistent tabs,
/// smooth transition animations, Android back handling, and the Add Expense FAB.
class SpendWiseShellScreen extends ConsumerWidget {
  const SpendWiseShellScreen({super.key, required this.user});

  final AuthUser user;

  void _openAddExpense(BuildContext context, WidgetRef ref) {
    showAddExpenseSheet(
      context,
      onViewTransactions: () => ref
          .read(navigationControllerProvider.notifier)
          .selectTab(AppTab.transactions),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTab = ref.watch(navigationControllerProvider);
    final navController = ref.read(navigationControllerProvider.notifier);

    final pages = <Widget>[
      HomeTabScreen(
        user: user,
        onNavigateTab: navController.selectTab,
        onAddExpense: () => _openAddExpense(context, ref),
      ),
      TransactionsTabScreen(
        onAddExpense: () => _openAddExpense(context, ref),
      ),
      const AnalyticsTabScreen(),
      const GoalsTabScreen(),
      ProfileTabScreen(user: user),
    ];

    return PopScope<Object?>(
      canPop: currentTab == AppTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          navController.handleBackPress();
        }
      },
      child: Scaffold(
        body: Stack(
          children: List<Widget>.generate(pages.length, (index) {
            final isSelected = index == currentTab.index;
            return Positioned.fill(
              child: IgnorePointer(
                ignoring: !isSelected,
                child: ExcludeSemantics(
                  excluding: !isSelected,
                  child: AnimatedOpacity(
                    opacity: isSelected ? 1 : 0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    child: AnimatedSlide(
                      offset: isSelected ? Offset.zero : const Offset(0, 0.015),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: TickerMode(
                        enabled: isSelected,
                        child: KeyedSubtree(
                          key: ValueKey<AppTab>(AppTab.values[index]),
                          child: pages[index],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        floatingActionButton: AddExpenseFab(
          extended: currentTab == AppTab.home || currentTab == AppTab.transactions,
          onPressed: () => _openAddExpense(context, ref),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        bottomNavigationBar: SpendWiseBottomNavBar(
          currentTab: currentTab,
          onTabSelected: navController.selectTab,
        ),
      ),
    );
  }
}
