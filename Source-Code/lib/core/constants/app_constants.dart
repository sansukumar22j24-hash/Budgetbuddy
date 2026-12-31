/// Application-wide constants and storage keys.
abstract final class AppConstants {
  // Secure storage keys (never store UPI PINs, CVVs, or banking passwords).
  static const String keyAccessToken = 'spendwise_access_token';
  static const String keyOnboardingComplete = 'spendwise_onboarding_complete';
  static const String keyThemeMode = 'spendwise_theme_mode';

  // Core weekly budget alert thresholds (%).
  static const List<int> budgetAlertThresholds = <int>[50, 75, 90, 100];

  // Python weekday() convention shared with FastAPI backend: 0=Monday .. 6=Sunday.
  static const int defaultWeekStartDay = 0;

  static const List<String> weekdayNames = <String>[
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
}
