import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../shell/widgets/upcoming_module_banner.dart';

/// Tab 4 — Goals (Savings goals & achievements placeholder).
///
/// Retains the active view filter across tab switches and clearly separates
/// upcoming Stages 20–21 from live completed modules.
class GoalsTabScreen extends StatefulWidget {
  const GoalsTabScreen({super.key});

  @override
  State<GoalsTabScreen> createState() => _GoalsTabScreenState();
}

class _GoalsTabScreenState extends State<GoalsTabScreen> {
  static const List<String> _sections = <String>['Goals', 'Challenges', 'Badges'];
  int _selectedSectionIndex = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedSection = _sections[_selectedSectionIndex];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Goals'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              key: const PageStorageKey<String>('goals_tab_scroll'),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                104,
              ),
              children: <Widget>[
                TabFilterStrip(
                  options: _sections,
                  selectedIndex: _selectedSectionIndex,
                  onSelected: (index) => setState(() => _selectedSectionIndex = index),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Viewing: $selectedSection',
                  key: const Key('goals_selected_section'),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                const UpcomingModuleCard(
                  icon: Icons.emoji_events_rounded,
                  title: 'Savings Goals & Achievements',
                  stageLabel: 'Upcoming · Stages 20–21',
                  description:
                      'Create ₹ savings targets, track deposits and withdrawals, '
                      'and earn weekly challenges and badges driven purely by '
                      'verified activity in SQLite.',
                  highlights: <String>[
                    'Progress-tracked goals with target dates (DD/MM/YYYY)',
                    'Deposit & withdrawal contribution history',
                    'Under-budget streaks, no-spend days & earned badges',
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
