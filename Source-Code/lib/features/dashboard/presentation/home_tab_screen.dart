import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/presentation/authenticated_home_screen.dart';
import '../../shell/models/app_tab.dart';
import '../../shell/widgets/upcoming_module_banner.dart';

/// Tab 1 — Home (Weekly budget dashboard shell).
///
/// Displays live authenticated user metadata and backend/SQLite health status.
/// Weekly spending calculations, progress ring, and auto-reset cards are
/// clearly separated as upcoming Stage 5–7 modules (zero hardcoded balances).
class HomeTabScreen extends ConsumerWidget {
  const HomeTabScreen({
    super.key,
    required this.user,
    required this.onNavigateTab,
    required this.onAddExpense,
  });

  final AuthUser user;
  final ValueChanged<AppTab> onNavigateTab;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final healthAsync = ref.watch(sessionHealthProvider);
    final prefs = user.preferences;
    final weekStartLabel =
        AppConstants.weekdayNames[(prefs?.weekStartDay ?? 0).clamp(0, 6)];
    final defaultLimit = CurrencyFormatter.formatPaise(
      prefs?.defaultWeeklyLimitPaise ?? 500000,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.appName),
        actions: <Widget>[
          IconButton(
            key: const Key('home_open_profile_button'),
            tooltip: 'Open Profile',
            onPressed: () => onNavigateTab(AppTab.profile),
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: isDark
                  ? AppColors.primaryContainerDark
                  : AppColors.primaryContainerLight,
              child: Text(
                user.initials,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              key: const PageStorageKey<String>('home_tab_scroll'),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                104,
              ),
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    gradient: isDark
                        ? AppColors.heroGradientDark
                        : AppColors.heroGradientLight,
                    borderRadius: BorderRadius.circular(AppRadius.xxl),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'Hello, ${user.fullName}',
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                            ),
                            child: Text(
                              '${AppConfig.currencySymbol} ${prefs?.currency ?? "INR"}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Configured week starts on $weekStartLabel · Default target $defaultLimit',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      healthAsync.when(
                        loading: () => const Row(
                          children: <Widget>[
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                'Verifying live SQLite connection...',
                                style: TextStyle(color: Colors.white, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                        error: (err, _) => Row(
                          children: <Widget>[
                            const Icon(
                              Icons.cloud_off_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                'Backend unreachable',
                                style: const TextStyle(color: Colors.white, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                        data: (status) => Row(
                          children: <Widget>[
                            Icon(
                              status.isHealthy
                                  ? Icons.verified_rounded
                                  : Icons.warning_amber_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                status.isHealthy
                                    ? 'Live · ${status.serverDateIst} (IST) · SQLite ready'
                                    : 'Backend degraded',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('Quick Navigation', style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _QuickNavTile(
                        icon: Icons.receipt_long_rounded,
                        label: 'Transactions',
                        onTap: () => onNavigateTab(AppTab.transactions),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _QuickNavTile(
                        icon: Icons.bar_chart_rounded,
                        label: 'Analytics',
                        onTap: () => onNavigateTab(AppTab.analytics),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _QuickNavTile(
                        icon: Icons.savings_rounded,
                        label: 'Goals',
                        onTap: () => onNavigateTab(AppTab.goals),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                UpcomingModuleCard(
                  icon: Icons.donut_large_rounded,
                  title: 'Weekly Budget Dashboard',
                  stageLabel: 'Upcoming · Stages 5–7',
                  description:
                      'Live weekly spending limit, remaining balance, utilization '
                      'percentage, and automatic weekly reset will appear here once '
                      'the backend budget APIs are implemented. No fake figures are shown.',
                  highlights: const <String>[
                    'Real-time integer-paise spending & remaining ₹ balance',
                    '50%, 75%, 90% and 100% smart budget threshold alerts',
                    'Automatic reset preserving full historical transactions',
                  ],
                  action: OutlinedButton.icon(
                    onPressed: onAddExpense,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Preview Add Expense'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickNavTile extends StatelessWidget {
  const _QuickNavTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final iconColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.md,
          ),
          child: Column(
            children: <Widget>[
              Icon(icon, color: iconColor, size: 24),
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
