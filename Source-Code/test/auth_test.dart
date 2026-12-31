import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/core/errors/app_exception.dart';
import 'package:spendwise/core/network/api_client.dart';
import 'package:spendwise/core/providers/core_providers.dart';
import 'package:spendwise/core/storage/secure_storage_service.dart';
import 'package:spendwise/features/auth/data/auth_repository.dart';
import 'package:spendwise/features/auth/presentation/auth_validators.dart';
import 'package:spendwise/features/auth/presentation/authenticated_home_screen.dart';
import 'package:spendwise/shared/models/health_status.dart';

class InMemorySecureStorage extends SecureStorageService {
  String? _token;
  bool _onboardingDone = false;

  @override
  Future<void> saveAccessToken(String token) async => _token = token;

  @override
  Future<String?> readAccessToken() async => _token;

  @override
  Future<void> deleteAccessToken() async => _token = null;

  @override
  Future<void> setOnboardingComplete(bool completed) async => _onboardingDone = completed;

  @override
  Future<bool> isOnboardingComplete() async => _onboardingDone;

  @override
  Future<void> clearSession() async => _token = null;
}

Map<String, dynamic> _sampleUserJson({
  int id = 1,
  String fullName = 'Aarav Sharma',
  String email = 'aarav@example.com',
}) {
  return <String, dynamic>{
    'id': id,
    'full_name': fullName,
    'email': email,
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
  };
}

const _sampleHealth = HealthStatus(
  status: 'ok',
  service: 'SpendWise API',
  version: '0.1.0',
  environment: 'test',
  currency: 'INR',
  timezone: 'Asia/Kolkata',
  dateFormat: 'DD/MM/YYYY',
  serverDateIst: '31/12/2026',
  serverDatetimeIst: '31/12/2026 12:55:00 IST',
  dbConnected: true,
  dbDialect: 'sqlite',
  foreignKeysEnabled: true,
  migrationRevision: '0002_revoked_tokens',
);

ProviderScope _buildTestScope({
  required InMemorySecureStorage storage,
  required MockClient mockClient,
}) {
  final apiClient = ApiClient(
    baseUrl: 'http://test.local/api/v1',
    httpClient: mockClient,
    readToken: storage.readAccessToken,
    onUnauthorized: storage.clearSession,
  );
  return ProviderScope(
    overrides: [
      secureStorageProvider.overrideWithValue(storage),
      apiClientProvider.overrideWithValue(apiClient),
      sessionHealthProvider.overrideWith((ref) async => _sampleHealth),
    ],
    child: const SpendWiseApp(),
  );
}

void main() {
  group('AuthValidators', () {
    test('validates name, email, password strength, and confirmation', () {
      expect(AuthValidators.validateName(''), isNotNull);
      expect(AuthValidators.validateName('A'), isNotNull);
      expect(AuthValidators.validateName('Aarav Sharma'), isNull);

      expect(AuthValidators.validateEmail('bad-email'), isNotNull);
      expect(AuthValidators.validateEmail('aarav@example.com'), isNull);

      expect(AuthValidators.validateNewPassword('short1'), isNotNull);
      expect(AuthValidators.validateNewPassword('onlyletters'), isNotNull);
      expect(AuthValidators.validateNewPassword('12345678'), isNotNull);
      expect(AuthValidators.validateNewPassword('StrongPass1'), isNull);

      expect(AuthValidators.validateConfirmPassword('Mismatch1', 'StrongPass1'), isNotNull);
      expect(AuthValidators.validateConfirmPassword('StrongPass1', 'StrongPass1'), isNull);
    });
  });

  group('AuthRepository', () {
    test('register persists JWT, duplicate returns 409 message, logout clears token', () async {
      final storage = InMemorySecureStorage();
      final seenAuthHeaders = <String?>[];
      final mockClient = MockClient((request) async {
        seenAuthHeaders.add(request.headers['Authorization']);
        if (request.url.path.endsWith('/auth/register')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (body['email'] == 'dup@example.com') {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'error': <String, dynamic>{
                  'code': 'HTTP_409',
                  'message': 'An account with this email already exists.',
                },
              }),
              409,
            );
          }
          return http.Response(
            jsonEncode(<String, dynamic>{
              'access_token': 'jwt-token-123',
              'token_type': 'bearer',
              'expires_in_seconds': 3600,
              'user': _sampleUserJson(email: body['email'].toString()),
            }),
            201,
          );
        }
        if (request.url.path.endsWith('/auth/logout')) {
          return http.Response(
            jsonEncode(<String, dynamic>{'message': 'Logged out successfully.'}),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final repo = AuthRepository(
        apiClient: ApiClient(
          baseUrl: 'http://test.local/api/v1',
          httpClient: mockClient,
          readToken: storage.readAccessToken,
          onUnauthorized: storage.clearSession,
        ),
        storage: storage,
      );

      final user = await repo.register(
        fullName: 'Aarav Sharma',
        email: 'AARAV@Example.COM',
        password: 'Password123',
      );
      expect(user.email, 'aarav@example.com');
      expect(await storage.readAccessToken(), 'jwt-token-123');

      await expectLater(
        () => repo.register(
          fullName: 'Dup User',
          email: 'dup@example.com',
          password: 'Password123',
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'An account with this email already exists.',
          ),
        ),
      );

      await repo.logout();
      expect(await storage.readAccessToken(), isNull);
      expect(seenAuthHeaders.last, 'Bearer jwt-token-123');
    });
  });

  group('Auth UI flows', () {
    testWidgets('validates login, surfaces invalid credentials, registers, and logs out',
        (tester) async {
      final storage = InMemorySecureStorage();
      var registeredEmail = '';

      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/auth/login')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (body['password'] != 'Password123') {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'error': <String, dynamic>{
                  'code': 'HTTP_401',
                  'message': 'Invalid email or password.',
                },
              }),
              401,
            );
          }
          return http.Response(
            jsonEncode(<String, dynamic>{
              'access_token': 'login-jwt',
              'token_type': 'bearer',
              'expires_in_seconds': 3600,
              'user': _sampleUserJson(email: body['email'].toString()),
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/auth/register')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (body['email'] == registeredEmail) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'error': <String, dynamic>{
                  'code': 'HTTP_409',
                  'message': 'An account with this email already exists.',
                },
              }),
              409,
            );
          }
          registeredEmail = body['email'].toString();
          return http.Response(
            jsonEncode(<String, dynamic>{
              'access_token': 'reg-jwt',
              'token_type': 'bearer',
              'expires_in_seconds': 3600,
              'user': _sampleUserJson(
                fullName: body['full_name'].toString(),
                email: registeredEmail,
              ),
            }),
            201,
          );
        }
        if (request.url.path.endsWith('/auth/logout')) {
          return http.Response(
            jsonEncode(<String, dynamic>{'message': 'Logged out successfully.'}),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      await tester.pumpWidget(_buildTestScope(storage: storage, mockClient: mockClient));
      await tester.pumpAndSettle();

      // Empty submit triggers client validation
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();
      expect(find.text('Please enter your email address.'), findsOneWidget);

      // Wrong password triggers backend 401 error banner
      await tester.enterText(find.byKey(const Key('login_email_field')), 'aarav@example.com');
      await tester.enterText(find.byKey(const Key('login_password_field')), 'WrongPass1');
      await tester.tap(find.byKey(const Key('login_submit_button')));
      await tester.pumpAndSettle();
      expect(find.text('Invalid email or password.'), findsOneWidget);

      // Navigate to Register screen and create account
      await tester.ensureVisible(find.byKey(const Key('go_to_register_button')));
      await tester.tap(find.byKey(const Key('go_to_register_button')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('register_name_field')), 'Kavya Iyer');
      await tester.enterText(find.byKey(const Key('register_email_field')), 'kavya@example.com');
      await tester.enterText(find.byKey(const Key('register_password_field')), 'Password123');
      await tester.enterText(find.byKey(const Key('register_confirm_field')), 'Password123');
      await tester.ensureVisible(find.byKey(const Key('register_submit_button')));
      await tester.tap(find.byKey(const Key('register_submit_button')));
      await tester.pumpAndSettle();

      // Lands cleanly on Home tab of the bottom navigation shell
      expect(find.text('Hello, Kavya Iyer'), findsOneWidget);
      expect(await storage.readAccessToken(), 'reg-jwt');

      // Navigate to Profile tab to inspect live account info & logout
      await tester.tap(find.byKey(const Key('bottom_nav_profile')));
      await tester.pumpAndSettle();

      expect(find.text('kavya@example.com').hitTestable(), findsOneWidget);
      final profileScroll = find.descendant(
        of: find.byKey(const PageStorageKey<String>('profile_tab_scroll')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('0002_revoked_tokens'),
        200,
        scrollable: profileScroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('0002_revoked_tokens').hitTestable(), findsOneWidget);

      // Logout via confirmation dialog revokes token & returns to LoginScreen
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

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('You have been signed out securely.'), findsOneWidget);
      expect(await storage.readAccessToken(), isNull);
    });

    testWidgets('restores persistent JWT session automatically on launch', (tester) async {
      final storage = InMemorySecureStorage();
      await storage.saveAccessToken('saved-jwt-token');

      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/auth/me') &&
            request.headers['Authorization'] == 'Bearer saved-jwt-token') {
          return http.Response(
            jsonEncode(_sampleUserJson(fullName: 'Meera Nair', email: 'meera@example.com')),
            200,
          );
        }
        return http.Response('{}', 401);
      });

      await tester.pumpWidget(_buildTestScope(storage: storage, mockClient: mockClient));
      await tester.pumpAndSettle();

      expect(find.text('Hello, Meera Nair'), findsOneWidget);
      await tester.tap(find.byKey(const Key('bottom_nav_profile')));
      await tester.pumpAndSettle();
      expect(find.text('meera@example.com').hitTestable(), findsOneWidget);
    });
  });
}
