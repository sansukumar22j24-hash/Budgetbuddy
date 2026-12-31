import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Reusable floating Add Expense button aligned with SpendWise fintech styling.
class AddExpenseFab extends StatelessWidget {
  const AddExpenseFab({
    super.key,
    required this.onPressed,
    this.extended = false,
  });

  final VoidCallback onPressed;
  final bool extended;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final fgColor = isDark ? AppColors.backgroundDark : Colors.white;

    return Tooltip(
      message: 'Add Expense',
      child: Material(
        color: bgColor,
        elevation: 4,
        shadowColor: bgColor.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: InkWell(
          key: const Key('add_expense_fab'),
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: extended ? AppSpacing.md + 2 : AppSpacing.md,
                vertical: AppSpacing.sm + 2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(Icons.add_rounded, color: fgColor, size: 24),
                  if (extended) ...<Widget>[
                    const SizedBox(width: AppSpacing.xxs + 2),
                    Text(
                      'Add Expense',
                      style: TextStyle(
                        color: fgColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
