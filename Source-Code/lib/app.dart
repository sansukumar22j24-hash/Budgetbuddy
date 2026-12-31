import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/constants/api_endpoints.dart';
import 'core/providers/core_providers.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_theme.dart';
import 'shared/models/health_status.dart';

/// Live health-check provider verifying Flutter -> FastAPI -> SQLite connectivity.
final backendHealthProvider = FutureProvider.autoDispose<HealthStatus>((ref) async {
  final apiClient = ref.watch(apiClientProvider);
  final json = await apiClient.getJson(ApiEndpoints.health, includeAuth: false);
  return HealthStatus.fromJson(json);
});

/// Root SpendWise application widget.
///
/// Stage 1 renders the real architecture & backend connectivity verification view.
/// Stage 2 replaces this home route with the Splash & Onboarding flow.
class SpendWiseApp extends StatelessWidget {
  const SpendWiseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const FoundationBootstrapScreen(),
    );
  }
}

class FoundationBootstrapScreen extends ConsumerWidget {
  const FoundationBootstrapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final healthAsync = ref.watch(backendHealthProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          AppConfig.appName,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Smart Weekly Spending Limit & Expense Manager',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: <Widget>[
                            _InfoPill(label: '${AppConfig.currencySymbol} ${AppConfig.currencyCode}'),
                            const _InfoPill(label: AppConfig.timezoneName),
                            const _InfoPill(label: 'DD/MM/YYYY'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Backend & Database Status',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            AppConfig.apiBaseUrl,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          healthAsync.when(
                            loading: () => const Row(
                              children: <Widget>[
                                SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2.2),
                                ),
                                SizedBox(width: AppSpacing.sm),
                                Text('Connecting to FastAPI backend...'),
                              ],
                            ),
                            error: (err, _) => Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    const Icon(
                                      Icons.cloud_off_rounded,
                                      color: AppColors.danger,
                                      size: 20,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Expanded(
                                      child: Text(
                                        'Backend not reachable',
                                        style: theme.textTheme.labelLarge?.copyWith(
                                          color: AppColors.danger,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(err.toString(), style: theme.textTheme.bodyMedium),
                              ],
                            ),
                            data: (status) => Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Icon(
                                      status.isHealthy
                                          ? Icons.verified_rounded
                                          : Icons.warning_amber_rounded,
                                      color: status.isHealthy
                                          ? AppColors.success
                                          : AppColors.warning,
                                      size: 20,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Text(
                                      status.isHealthy
                                          ? 'Connected to SQLite'
                                          : 'Service degraded',
                                      style: theme.textTheme.labelLarge?.copyWith(
                                        color: status.isHealthy
                                            ? AppColors.success
                                            : AppColors.warning,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                _StatusRow(label: 'Service', value: status.service),
                                _StatusRow(label: 'Date (IST)', value: status.serverDateIst),
                                _StatusRow(label: 'Database', value: status.dbDialect.toUpperCase()),
                                _StatusRow(
                                  label: 'Foreign Keys',
                                  value: status.foreignKeysEnabled == true ? 'Enabled' : 'Check',
                                ),
                                _StatusRow(
                                  label: 'Migration',
                                  value: status.migrationRevision ?? 'None',
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          FilledButton.icon(
                            onPressed: () => ref.invalidate(backendHealthProvider),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Recheck Connection'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Stage 1 of 25 • Architecture, SQLite schema, migrations & API core ready',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(label, style: theme.textTheme.bodyMedium),
          Text(value, style: theme.textTheme.labelLarge),
        ],
      ),
    );
  }
}
