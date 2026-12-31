import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/api_endpoints.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/models/health_status.dart';
import '../controllers/auth_controller.dart';
import '../models/auth_models.dart';

/// Live health-check provider verifying FastAPI -> SQLite connectivity.
final sessionHealthProvider = FutureProvider.autoDispose<HealthStatus>((ref) async {
  final apiClient = ref.watch(apiClientProvider);
  final json = await apiClient.getJson(ApiEndpoints.health, includeAuth: false);
  return HealthStatus.fromJson(json);
});

/// Authenticated landing screen displaying real user profile, JWT session state,
/// backend health status, and secure logout until the full Dashboard stage is added.
class AuthenticatedHomeScreen extends ConsumerWidget {
  const AuthenticatedHomeScreen({super.key, required this.user});

  final AuthUser user;

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out of SpendWise?'),
        content: const Text(
          'Your current session token will be revoked on the server and cleared '
          'from secure device storage.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_logout_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (shouldLogout == true) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authState = ref.watch(authControllerProvider);
    final healthAsync = ref.watch(sessionHealthProvider);
    final prefs = user.preferences;
    final weekStartLabel = AppConstants.weekdayNames[
        (prefs?.weekStartDay ?? 0).clamp(0, 6)];

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.appName),
        actions: <Widget>[
          IconButton(
            key: const Key('logout_icon_button'),
            tooltip: 'Sign out',
            onPressed: authState.isSubmitting
                ? null
                : () => _confirmLogout(context, ref),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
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
                    child: Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          child: Text(
                            user.initials,
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                user.fullName,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user.email,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.86),
                                ),
                              ),
                            ],
                          ),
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
                          Text('Account & Defaults', style: theme.textTheme.titleMedium),
                          const SizedBox(height: AppSpacing.sm),
                          _DetailRow(label: 'Member Since', value: user.createdAtIst),
                          _DetailRow(
                            label: 'Currency',
                            value: '${AppConfig.currencySymbol} ${prefs?.currency ?? "INR"}',
                          ),
                          _DetailRow(
                            label: 'Timezone',
                            value: prefs?.timezone ?? AppConfig.timezoneName,
                          ),
                          _DetailRow(label: 'Week Starts', value: weekStartLabel),
                          _DetailRow(
                            label: 'Default Limit',
                            value: CurrencyFormatter.formatPaise(
                              prefs?.defaultWeeklyLimitPaise ?? 500000,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Backend & Database Status', style: theme.textTheme.titleMedium),
                          const SizedBox(height: AppSpacing.sm),
                          healthAsync.when(
                            loading: () => const Row(
                              children: <Widget>[
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                                SizedBox(width: AppSpacing.sm),
                                Expanded(child: Text('Checking backend status...')),
                              ],
                            ),
                            error: (err, _) => Text(
                              err.toString(),
                              style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.danger),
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
                                      size: 18,
                                      color: status.isHealthy
                                          ? AppColors.success
                                          : AppColors.warning,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Expanded(
                                      child: Text(
                                        status.isHealthy
                                            ? 'JWT session active • SQLite connected'
                                            : 'Service degraded',
                                        style: theme.textTheme.labelLarge?.copyWith(
                                          color: status.isHealthy
                                              ? AppColors.success
                                              : AppColors.warning,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                _DetailRow(label: 'Date (IST)', value: status.serverDateIst),
                                _DetailRow(
                                  label: 'Migration',
                                  value: status.migrationRevision ?? 'None',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  OutlinedButton.icon(
                    key: const Key('logout_button'),
                    onPressed: authState.isSubmitting
                        ? null
                        : () => _confirmLogout(context, ref),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: Text(authState.isSubmitting ? 'Signing out...' : 'Sign Out'),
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Text(label, style: theme.textTheme.bodyMedium),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelLarge,
            ),
          ),
        ],
      ),
    );
  }
}
