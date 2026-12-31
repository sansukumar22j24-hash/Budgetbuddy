import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../shell/widgets/upcoming_module_banner.dart';

/// Tab 2 — Transactions (Expense & Income history placeholder).
///
/// Retains the active filter chip across tab switches to verify state preservation
/// while clearly marking backend transaction CRUD as upcoming (Stages 8–15).
class TransactionsTabScreen extends StatefulWidget {
  const TransactionsTabScreen({super.key, required this.onAddExpense});

  final VoidCallback onAddExpense;

  @override
  State<TransactionsTabScreen> createState() => _TransactionsTabScreenState();
}

class _TransactionsTabScreenState extends State<TransactionsTabScreen> {
  static const List<String> _filters = <String>[
    'All',
    'Expenses',
    'Income',
    'Recurring',
    'Split',
  ];

  int _selectedFilterIndex = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedLabel = _filters[_selectedFilterIndex];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              key: const PageStorageKey<String>('transactions_tab_scroll'),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                104,
              ),
              children: <Widget>[
                TabFilterStrip(
                  options: _filters,
                  selectedIndex: _selectedFilterIndex,
                  onSelected: (index) => setState(() => _selectedFilterIndex = index),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Selected filter: $selectedLabel',
                  key: const Key('transactions_selected_filter'),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                UpcomingModuleCard(
                  icon: Icons.receipt_long_rounded,
                  title: 'Expense & Income Ledger',
                  stageLabel: 'Upcoming · Stages 8–15',
                  description:
                      'Your real SQLite-backed transaction history, search, date '
                      'filters (DD/MM/YYYY), recurring entries, and split expense '
                      'tracking will load here. No demo transactions are shown.',
                  highlights: const <String>[
                    'Add, edit, and delete expenses with instant weekly recalculation',
                    'Track income, custom categories & non-sensitive payment methods',
                    'Split expenses cleanly without losing a single paisa',
                  ],
                  action: FilledButton.icon(
                    onPressed: widget.onAddExpense,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Expense'),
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
