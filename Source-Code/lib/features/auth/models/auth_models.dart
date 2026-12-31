/// Safe user preferences returned alongside authenticated profile responses.
class UserPreferences {
  const UserPreferences({
    required this.currency,
    required this.timezone,
    required this.dateFormat,
    required this.weekStartDay,
    required this.defaultWeeklyLimitPaise,
    required this.autoResetEnabled,
    required this.themeMode,
  });

  final String currency;
  final String timezone;
  final String dateFormat;
  final int weekStartDay;
  final int defaultWeeklyLimitPaise;
  final bool autoResetEnabled;
  final String themeMode;

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      currency: json['currency']?.toString() ?? 'INR',
      timezone: json['timezone']?.toString() ?? 'Asia/Kolkata',
      dateFormat: json['date_format']?.toString() ?? 'DD/MM/YYYY',
      weekStartDay: (json['week_start_day'] as num?)?.toInt() ?? 0,
      defaultWeeklyLimitPaise:
          (json['default_weekly_limit_paise'] as num?)?.toInt() ?? 500000,
      autoResetEnabled: json['auto_reset_enabled'] != false,
      themeMode: json['theme_mode']?.toString() ?? 'system',
    );
  }
}

/// Public authenticated user model (never contains passwords or hashes).
class AuthUser {
  const AuthUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.isActive,
    required this.createdAtIst,
    this.phoneNumber,
    this.avatarKey,
    this.preferences,
  });

  final int id;
  final String fullName;
  final String email;
  final String? phoneNumber;
  final String? avatarKey;
  final bool isActive;
  final String createdAtIst;
  final UserPreferences? preferences;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) {
      return 'SW';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final prefsRaw = json['preferences'];
    return AuthUser(
      id: (json['id'] as num).toInt(),
      fullName: json['full_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString(),
      avatarKey: json['avatar_key']?.toString(),
      isActive: json['is_active'] != false,
      createdAtIst: json['created_at_ist']?.toString() ?? '--/--/----',
      preferences: prefsRaw is Map<String, dynamic>
          ? UserPreferences.fromJson(prefsRaw)
          : null,
    );
  }
}

/// Active authenticated session returned by login and registration APIs.
class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.tokenType,
    required this.expiresInSeconds,
    required this.user,
  });

  final String accessToken;
  final String tokenType;
  final int expiresInSeconds;
  final AuthUser user;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      accessToken: json['access_token']?.toString() ?? '',
      tokenType: json['token_type']?.toString() ?? 'bearer',
      expiresInSeconds: (json['expires_in_seconds'] as num?)?.toInt() ?? 3600,
      user: AuthUser.fromJson(
        (json['user'] as Map<String, dynamic>?) ?? const <String, dynamic>{},
      ),
    );
  }
}

enum AuthStatus { checking, unauthenticated, authenticated, offlineWithSession }

/// Immutable authentication state exposed via Riverpod.
class AuthState {
  const AuthState({
    required this.status,
    this.user,
    this.isSubmitting = false,
    this.errorMessage,
    this.infoMessage,
  });

  const AuthState.checking() : this(status: AuthStatus.checking);

  const AuthState.unauthenticated({String? errorMessage, String? infoMessage})
      : this(
          status: AuthStatus.unauthenticated,
          errorMessage: errorMessage,
          infoMessage: infoMessage,
        );

  const AuthState.authenticated(AuthUser user, {bool isSubmitting = false})
      : this(
          status: AuthStatus.authenticated,
          user: user,
          isSubmitting: isSubmitting,
        );

  const AuthState.offlineWithSession(String message)
      : this(status: AuthStatus.offlineWithSession, errorMessage: message);

  final AuthStatus status;
  final AuthUser? user;
  final bool isSubmitting;
  final String? errorMessage;
  final String? infoMessage;

  AuthState copyWith({
    AuthStatus? status,
    AuthUser? user,
    bool? isSubmitting,
    String? errorMessage,
    String? infoMessage,
    bool clearMessages = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearMessages ? null : (infoMessage ?? this.infoMessage),
    );
  }
}
