import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/controllers/auth_controller.dart';
import 'features/auth/models/auth_models.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/widgets/auth_header.dart';
import 'features/shell/controllers/navigation_controller.dart';
import 'features/shell/presentation/spendwise_shell_screen.dart';

/// Root SpendWise application widget with persistent JWT auth routing.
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
      home: const AuthGate(),
    );
  }
}

/// Switches cleanly between session check, login/registration, offline retry,
/// and the authenticated user home screen.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);

    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (previous?.status == AuthStatus.authenticated &&
          next.status == AuthStatus.unauthenticated) {
        ref.read(navigationControllerProvider.notifier).reset();
      }
    });

    return switch (authState.status) {
      AuthStatus.checking => const _SessionCheckingScreen(),
      AuthStatus.authenticated => SpendWiseShellScreen(user: authState.user!),
      AuthStatus.offlineWithSession => _OfflineSessionScreen(
          message: authState.errorMessage ?? 'Unable to verify your session right now.',
        ),
      AuthStatus.unauthenticated => const LoginScreen(),
    };
  }
}

class _SessionCheckingScreen extends StatelessWidget {
  const _SessionCheckingScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: isDark
                        ? AppColors.heroGradientDark
                        : AppColors.heroGradientLight,
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(AppConfig.appName, style: theme.textTheme.headlineMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Restoring your secure session...',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OfflineSessionScreen extends ConsumerWidget {
  const _OfflineSessionScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text('Connection needed', style: theme.textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.sm),
                      AuthStatusBanner(message: message, isError: true),
                      const SizedBox(height: AppSpacing.lg),
                      FilledButton.icon(
                        onPressed: () =>
                            ref.read(authControllerProvider.notifier).restoreSession(),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Retry Connection'),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      TextButton(
                        onPressed: () => ref
                            .read(authControllerProvider.notifier)
                            .signOutOfflineSession(),
                        child: const Text('Use a different account'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
