import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import 'upcoming_module_banner.dart';

/// Opens the Add Expense quick action modal sheet.
///
/// Clearly communicates that persistent expense creation (`POST /api/v1/expenses`)
/// is scheduled for Stage 8 so no fake records are written or displayed.
Future<void> showAddExpenseSheet(
  BuildContext context, {
  required VoidCallback onViewTransactions,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final isDark = theme.brightness == Brightness.dark;
      final iconBg =
          isDark ? AppColors.primaryContainerDark : AppColors.primaryContainerLight;
      final iconColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;

      return Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xs,
          AppSpacing.xl,
          AppSpacing.xl + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(Icons.add_card_rounded, color: iconColor, size: 22),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Add Expense', style: theme.textTheme.titleLarge),
                        const SizedBox(height: 2),
                        const ModuleStageBadge(label: 'Planned · Stage 8'),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Expense entry is intentionally held back until the live '
                'FastAPI expense endpoint and atomic weekly budget calculator '
                'are wired in Stage 8. No placeholder or fake transactions are saved.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.surfaceMutedDark
                      : AppColors.surfaceMutedLight,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Ready in database schema',
                      style: theme.textTheme.labelLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '• Exact integer paise (${AppConfig.currencySymbol} ${AppConfig.currencyCode}) math\n'
                      '• Instant weekly limit deduction & 50/75/90/100% alerts\n'
                      '• Categories, payment methods & split support\n'
                      '• Dates saved in DD/MM/YYYY (${AppConfig.timezoneName})',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                key: const Key('sheet_view_transactions_button'),
                onPressed: () {
                  Navigator.of(sheetContext).pop();
                  onViewTransactions();
                },
                icon: const Icon(Icons.receipt_long_rounded, size: 18),
                label: const Text('View Transactions Tab'),
              ),
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                key: const Key('sheet_close_button'),
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      );
    },
  );
}
