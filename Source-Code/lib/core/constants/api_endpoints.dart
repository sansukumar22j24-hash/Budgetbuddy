/// Single source of truth for REST API v1 relative paths.
abstract final class ApiEndpoints {
  static const String health = '/health';

  // Reserved for subsequent implementation stages (2–23).
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String dashboard = '/dashboard';
  static const String weeklyBudgets = '/budgets/weekly';
  static const String expenses = '/expenses';
  static const String income = '/income';
  static const String categories = '/categories';
  static const String recurring = '/recurring';
  static const String paymentMethods = '/payment-methods';
  static const String analytics = '/analytics';
  static const String notifications = '/notifications';
  static const String savingsGoals = '/savings-goals';
  static const String challenges = '/challenges';
  static const String achievements = '/achievements';
  static const String reports = '/reports';
  static const String preferences = '/preferences';
}
