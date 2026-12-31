import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../models/auth_models.dart';

/// Repository connecting SpendWise authentication flows to FastAPI and secure storage.
class AuthRepository {
  AuthRepository({
    required this._apiClient,
    required this._storage,
  });

  final ApiClient _apiClient;
  final SecureStorageService _storage;

  Future<String?> readStoredToken() => _storage.readAccessToken();

  Future<AuthUser> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final json = await _apiClient.postJson(
      ApiEndpoints.register,
      includeAuth: false,
      body: <String, String>{
        'full_name': fullName.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
      },
    );
    final session = AuthSession.fromJson(json);
    await _storage.saveAccessToken(session.accessToken);
    return session.user;
  }

  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    final json = await _apiClient.postJson(
      ApiEndpoints.login,
      includeAuth: false,
      body: <String, String>{
        'email': email.trim().toLowerCase(),
        'password': password,
      },
    );
    final session = AuthSession.fromJson(json);
    await _storage.saveAccessToken(session.accessToken);
    return session.user;
  }

  Future<AuthUser> fetchCurrentUser() async {
    final json = await _apiClient.getJson(ApiEndpoints.me, includeAuth: true);
    return AuthUser.fromJson(json);
  }

  /// Revokes the active JWT server-side (best-effort) and always clears local storage.
  Future<void> logout() async {
    try {
      final token = await _storage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        await _apiClient.postJson(ApiEndpoints.logout, includeAuth: true);
      }
    } catch (_) {
      // Local logout must succeed even if backend is temporarily unreachable
      // or the token already expired.
    } finally {
      await _storage.clearSession();
    }
  }

  Future<void> clearLocalSession() => _storage.clearSession();
}
