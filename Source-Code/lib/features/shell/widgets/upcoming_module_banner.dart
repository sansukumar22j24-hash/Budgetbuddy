import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// Clearly marks modules that are scheduled for later stages, keeping them
/// visually separated from live, backend-connected features.
class ModuleStageBadge extends StatelessWidget {
  const ModuleStageBadge({
    super.key,
    required this.label,
    this.isLive = false,
  });

  final String label;
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final color = isLive ? AppColors.success : AppColors.warning;
    final icon = isLive ? Icons.verified_rounded : Icons.schedule_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs + 2,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable empty/upcoming card for placeholder tabs awaiting backend APIs.
class UpcomingModuleCard extends StatelessWidget {
  const UpcomingModuleCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.stageLabel,
    this.highlights = const <String>[],
    this.action,
  });

  final IconData icon;
  final String title;
  final String description;
  final String stageLabel;
  final List<String> highlights;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final iconBg =
        isDark ? AppColors.primaryContainerDark : AppColors.primaryContainerLight;
    final iconColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(title, style: theme.textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.xxs),
                      ModuleStageBadge(label: stageLabel),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(description, style: theme.textTheme.bodyMedium),
            if (highlights.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              ...highlights.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.arrow_right_rounded,
                        size: 18,
                        color: iconColor,
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Expanded(
                        child: Text(item, style: theme.textTheme.bodyMedium),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (action != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Reusable horizontal filter chip selector that keeps state local inside tabs.
class TabFilterStrip extends StatelessWidget {
  const TabFilterStrip({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeBg = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final activeFg = isDark ? AppColors.backgroundDark : Colors.white;
    final inactiveBg = isDark ? AppColors.surfaceMutedDark : AppColors.surfaceMutedLight;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List<Widget>.generate(options.length, (index) {
          final isSelected = index == selectedIndex;
          return Padding(
            padding: EdgeInsets.only(
              right: index == options.length - 1 ? 0 : AppSpacing.xs,
            ),
            child: ChoiceChip(
              key: Key('filter_chip_${options[index].toLowerCase()}'),
              label: Text(options[index]),
              selected: isSelected,
              showCheckmark: false,
              onSelected: (_) => onSelected(index),
              selectedColor: activeBg,
              backgroundColor: inactiveBg,
              side: BorderSide(color: isSelected ? activeBg : border),
              labelStyle: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? activeFg : theme.colorScheme.onSurface,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          );
        }),
      ),
    );
  }
}
