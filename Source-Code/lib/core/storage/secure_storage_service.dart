import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/app_constants.dart';

/// Encrypted key-value storage wrapper for auth tokens and safe app flags.
///
/// Security guarantee: never stores UPI PINs, card CVVs, or banking passwords.
class SecureStorageService {
  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  Future<void> saveAccessToken(String token) {
    return _storage.write(key: AppConstants.keyAccessToken, value: token);
  }

  Future<String?> readAccessToken() {
    return _storage.read(key: AppConstants.keyAccessToken);
  }

  Future<void> deleteAccessToken() {
    return _storage.delete(key: AppConstants.keyAccessToken);
  }

  Future<void> setOnboardingComplete(bool completed) {
    return _storage.write(
      key: AppConstants.keyOnboardingComplete,
      value: completed ? 'true' : 'false',
    );
  }

  Future<bool> isOnboardingComplete() async {
    final value = await _storage.read(key: AppConstants.keyOnboardingComplete);
    return value == 'true';
  }

  Future<void> clearSession() async {
    await deleteAccessToken();
  }
}
