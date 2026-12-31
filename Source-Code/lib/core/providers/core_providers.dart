import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import '../storage/secure_storage_service.dart';

/// Secure token storage singleton provider.
final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

/// Shared REST API client provider wired to encrypted token storage.
final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final client = ApiClient(
    readToken: storage.readAccessToken,
    onUnauthorized: storage.clearSession,
  );
  ref.onDispose(client.dispose);
  return client;
});
