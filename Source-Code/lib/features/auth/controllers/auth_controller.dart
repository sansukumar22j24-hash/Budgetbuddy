import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/providers/core_providers.dart';
import '../data/auth_repository.dart';
import '../models/auth_models.dart';

/// AuthRepository provider wired to the shared ApiClient and SecureStorageService.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    apiClient: ref.watch(apiClientProvider),
    storage: ref.watch(secureStorageProvider),
  );
});

/// Central authentication state manager supporting persistent JWT sessions.
final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future<void>.microtask(restoreSession);
    return const AuthState.checking();
  }

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  /// Restores an existing secure session on launch by validating JWT with `/auth/me`.
  Future<void> restoreSession() async {
    state = const AuthState.checking();
    final token = await _repository.readStoredToken();
    if (token == null || token.isEmpty) {
      state = const AuthState.unauthenticated();
      return;
    }

    try {
      final user = await _repository.fetchCurrentUser();
      state = AuthState.authenticated(user);
    } on AuthException {
      await _repository.clearLocalSession();
      state = const AuthState.unauthenticated(
        infoMessage: 'Your session expired. Please sign in again.',
      );
    } on AppException catch (err) {
      // Preserve the stored token when offline so users do not lose their session.
      state = AuthState.offlineWithSession(err.message);
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isSubmitting: true, clearMessages: true);
    try {
      final user = await _repository.login(email: email, password: password);
      state = AuthState.authenticated(user);
      return true;
    } on AppException catch (err) {
      state = AuthState.unauthenticated(errorMessage: err.message);
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isSubmitting: true, clearMessages: true);
    try {
      final user = await _repository.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      state = AuthState.authenticated(user);
      return true;
    } on AppException catch (err) {
      state = AuthState.unauthenticated(errorMessage: err.message);
      return false;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isSubmitting: true, clearMessages: true);
    await _repository.logout();
    state = const AuthState.unauthenticated(
      infoMessage: 'You have been signed out securely.',
    );
  }

  Future<void> signOutOfflineSession() async {
    await _repository.clearLocalSession();
    state = const AuthState.unauthenticated();
  }

  void clearMessages() {
    state = state.copyWith(clearMessages: true);
  }
}
