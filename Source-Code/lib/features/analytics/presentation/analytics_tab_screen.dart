import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../shell/widgets/upcoming_module_banner.dart';

/// Tab 3 — Analytics (Spending charts & reports placeholder).
///
/// Retains the active timeframe selection across tab switches and clearly marks
/// charts, insights, and reports as upcoming Stages 16–19 & 22.
class AnalyticsTabScreen extends StatefulWidget {
  const AnalyticsTabScreen({super.key});

  @override
  State<AnalyticsTabScreen> createState() => _AnalyticsTabScreenState();
}

class _AnalyticsTabScreenState extends State<AnalyticsTabScreen> {
  static const List<String> _periods = <String>['Weekly', 'Monthly', 'Yearly'];
  int _selectedPeriodIndex = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedPeriod = _periods[_selectedPeriodIndex];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              key: const PageStorageKey<String>('analytics_tab_scroll'),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                104,
              ),
              children: <Widget>[
                TabFilterStrip(
                  options: _periods,
                  selectedIndex: _selectedPeriodIndex,
                  onSelected: (index) => setState(() => _selectedPeriodIndex = index),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Report view: $selectedPeriod',
                  key: const Key('analytics_selected_period'),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                const UpcomingModuleCard(
                  icon: Icons.bar_chart_rounded,
                  title: 'Spending Analytics & Reports',
                  stageLabel: 'Upcoming · Stages 16–19 & 22',
                  description:
                      'Interactive fl_chart breakdowns, week-over-week comparisons, '
                      'spending calendar heatmap, smart insights, and PDF/CSV exports '
                      'will render strictly from real database records.',
                  highlights: <String>[
                    'Category donut & weekly comparison bar charts',
                    'Overspend forecast & unusual spending detection',
                    'Monthly/yearly summaries with PDF and CSV export',
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
