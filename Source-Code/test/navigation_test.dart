import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/core/network/api_client.dart';
import 'package:spendwise/core/providers/core_providers.dart';
import 'package:spendwise/core/storage/secure_storage_service.dart';
import 'package:spendwise/core/theme/app_theme.dart';
import 'package:spendwise/features/auth/models/auth_models.dart';
import 'package:spendwise/features/auth/presentation/authenticated_home_screen.dart';
import 'package:spendwise/features/shell/controllers/navigation_controller.dart';
import 'package:spendwise/features/shell/models/app_tab.dart';
import 'package:spendwise/features/shell/presentation/spendwise_shell_screen.dart';
import 'package:spendwise/shared/models/health_status.dart';

class _FakeStorage extends SecureStorageService {
  String? token;
  bool onboardingComplete = false;

  @override
  Future<void> saveAccessToken(String value) async => token = value;

  @override
  Future<String?> readAccessToken() async => token;

  @override
  Future<void> deleteAccessToken() async => token = null;

  @override
  Future<void> setOnboardingComplete(bool completed) async =>
      onboardingComplete = completed;

  @override
  Future<bool> isOnboardingComplete() async => onboardingComplete;

  @override
  Future<void> clearSession() async => token = null;
}

const _sampleUser = AuthUser(
  id: 7,
  fullName: 'Rohan Verma',
  email: 'rohan@example.com',
  isActive: true,
  createdAtIst: '31/12/2026',
  preferences: UserPreferences(
    currency: 'INR',
    timezone: 'Asia/Kolkata',
    dateFormat: 'DD/MM/YYYY',
    weekStartDay: 0,
    defaultWeeklyLimitPaise: 500000,
    autoResetEnabled: true,
    themeMode: 'system',
  ),
);

const _sampleHealth = HealthStatus(
  status: 'ok',
  service: 'SpendWise API',
  version: '0.1.0',
  environment: 'test',
  currency: 'INR',
  timezone: 'Asia/Kolkata',
  dateFormat: 'DD/MM/YYYY',
  serverDateIst: '31/12/2026',
  serverDatetimeIst: '31/12/2026 14:45:00 IST',
  dbConnected: true,
  dbDialect: 'sqlite',
  foreignKeysEnabled: true,
  migrationRevision: '0002_revoked_tokens',
);

void main() {
  test('NavigationController handles tab switching and back navigation', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(navigationControllerProvider), AppTab.home);
    expect(container.read(navigationControllerProvider.notifier).handleBackPress(), isFalse);

    container.read(navigationControllerProvider.notifier).selectTab(AppTab.analytics);
    expect(container.read(navigationControllerProvider), AppTab.analytics);

    final consumed = container.read(navigationControllerProvider.notifier).handleBackPress();
    expect(consumed, isTrue);
    expect(container.read(navigationControllerProvider), AppTab.home);
  });

  testWidgets(
      'all 5 tabs switch smoothly, preserve state, avoid reloads, and handle FAB & back',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var healthFetchCount = 0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionHealthProvider.overrideWith((ref) async {
            healthFetchCount += 1;
            return _sampleHealth;
          }),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          home: const SpendWiseShellScreen(user: _sampleUser),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Home is active & health loaded once
    expect(find.text('Hello, Rohan Verma').hitTestable(), findsOneWidget);
    expect(healthFetchCount, 1);

    // Tab 2: Transactions -> select Expenses filter
    await tester.tap(find.byKey(AppTab.transactions.navKey));
    await tester.pumpAndSettle();
    expect(find.text('Selected filter: All').hitTestable(), findsOneWidget);
    await tester.tap(find.byKey(const Key('filter_chip_expenses')));
    await tester.pumpAndSettle();
    expect(find.text('Selected filter: Expenses').hitTestable(), findsOneWidget);

    // Tab 3: Analytics -> select Monthly period
    await tester.tap(find.byKey(AppTab.analytics.navKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter_chip_monthly')));
    await tester.pumpAndSettle();
    expect(find.text('Report view: Monthly').hitTestable(), findsOneWidget);

    // Tab 4: Goals -> select Badges section (scroll horizontally if narrow)
    await tester.tap(find.byKey(AppTab.goals.navKey));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('filter_chip_badges')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter_chip_badges')));
    await tester.pumpAndSettle();
    expect(find.text('Viewing: Badges').hitTestable(), findsOneWidget);

    // Tab 5: Profile -> live user info visible
    await tester.tap(find.byKey(AppTab.profile.navKey));
    await tester.pumpAndSettle();
    expect(find.text('rohan@example.com').hitTestable(), findsOneWidget);

    // Switch back to Transactions, Analytics & Goals -> state preserved!
    await tester.tap(find.byKey(AppTab.transactions.navKey));
    await tester.pumpAndSettle();
    expect(find.text('Selected filter: Expenses').hitTestable(), findsOneWidget);

    await tester.tap(find.byKey(AppTab.analytics.navKey));
    await tester.pumpAndSettle();
    expect(find.text('Report view: Monthly').hitTestable(), findsOneWidget);

    await tester.tap(find.byKey(AppTab.goals.navKey));
    await tester.pumpAndSettle();
    expect(find.text('Viewing: Badges').hitTestable(), findsOneWidget);

    // Health provider was NOT reloaded while switching between all 5 tabs
    expect(healthFetchCount, 1);

    // Android back press from Goals returns to Home tab instead of popping
    final backHandled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(backHandled, isTrue);
    expect(find.text('Hello, Rohan Verma').hitTestable(), findsOneWidget);

    // Floating Add Expense button opens modal sheet & routes to Transactions
    await tester.tap(find.byKey(const Key('add_expense_fab')));
    await tester.pumpAndSettle();
    expect(find.text('Planned · Stage 8'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sheet_view_transactions_button')));
    await tester.pumpAndSettle();
    expect(find.text('Selected filter: Expenses').hitTestable(), findsOneWidget);
  });

  testWidgets('renders cleanly in dark mode on narrow screens without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionHealthProvider.overrideWith((ref) async => _sampleHealth),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.dark,
          home: const SpendWiseShellScreen(user: _sampleUser),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hello, Rohan Verma').hitTestable(), findsOneWidget);

    await tester.tap(find.byKey(AppTab.profile.navKey));
    await tester.pumpAndSettle();
    expect(find.text('rohan@example.com').hitTestable(), findsOneWidget);
  });

  testWidgets('logout resets active tab back to Home and preserves onboarding flag',
      (tester) async {
    final storage = _FakeStorage()
      ..token = 'jwt-saved'
      ..onboardingComplete = true;

    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/auth/me')) {
        return http.Response(
          jsonEncode(<String, dynamic>{
            'id': 7,
            'full_name': 'Rohan Verma',
            'email': 'rohan@example.com',
            'is_active': true,
            'created_at_ist': '31/12/2026',
            'preferences': <String, dynamic>{
              'currency': 'INR',
              'timezone': 'Asia/Kolkata',
              'date_format': 'DD/MM/YYYY',
              'week_start_day': 0,
              'default_weekly_limit_paise': 500000,
              'auto_reset_enabled': true,
              'theme_mode': 'system',
            },
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/auth/logout')) {
        return http.Response(jsonEncode(<String, dynamic>{'message': 'ok'}), 200);
      }
      return http.Response('{}', 404);
    });

    final container = ProviderContainer(
      overrides: [
        secureStorageProvider.overrideWithValue(storage),
        apiClientProvider.overrideWithValue(
          ApiClient(
            baseUrl: 'http://test.local/api/v1',
            httpClient: mockClient,
            readToken: storage.readAccessToken,
            onUnauthorized: storage.clearSession,
          ),
        ),
        sessionHealthProvider.overrideWith((ref) async => _sampleHealth),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SpendWiseApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AppTab.profile.navKey));
    await tester.pumpAndSettle();
    expect(container.read(navigationControllerProvider), AppTab.profile);

    final profileScroll = find.descendant(
      of: find.byKey(const PageStorageKey<String>('profile_tab_scroll')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('logout_button')),
      200,
      scrollable: profileScroll,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logout_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_logout_button')));
    await tester.pumpAndSettle();

    expect(container.read(navigationControllerProvider), AppTab.home);
    expect(await storage.isOnboardingComplete(), isTrue);
    expect(await storage.readAccessToken(), isNull);
  });
}
