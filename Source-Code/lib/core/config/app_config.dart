import 'package:flutter/foundation.dart';

/// Environment and locale configuration for SpendWise.
abstract final class AppConfig {
  static const String appName = 'SpendWise';
  static const String appVersion = '0.1.0';
  static const String currencyCode = 'INR';
  static const String currencySymbol = '₹';
  static const String timezoneName = 'Asia/Kolkata';
  static const String dateFormatPattern = 'dd/MM/yyyy';

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Resolves the FastAPI v1 base URL cleanly across Web, Android, and desktop.
  ///
  /// Override on physical devices via:
  /// `flutter run --dart-define=API_BASE_URL=http://<LAN_IP>:8000/api/v1`
  static String get apiBaseUrl {
    if (_envBaseUrl.trim().isNotEmpty) {
      return _envBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api/v1';
    }
    return 'http://127.0.0.1:8000/api/v1';
  }

  static const Duration apiTimeout = Duration(seconds: 15);
}
