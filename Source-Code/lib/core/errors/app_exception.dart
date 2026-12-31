/// Typed application error hierarchy for API, network, auth, and validation states.
sealed class AppException implements Exception {
  const AppException(this.message, {this.code, this.statusCode});

  final String message;
  final String? code;
  final int? statusCode;

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  const NetworkException(
    super.message, {
    super.code = 'NETWORK_ERROR',
    super.statusCode,
  });
}

class AuthException extends AppException {
  const AuthException(
    super.message, {
    super.code = 'AUTH_ERROR',
    super.statusCode = 401,
  });
}

class ValidationException extends AppException {
  const ValidationException(
    super.message, {
    super.code = 'VALIDATION_ERROR',
    super.statusCode = 422,
  });
}

class ApiException extends AppException {
  const ApiException(
    super.message, {
    super.code = 'API_ERROR',
    super.statusCode,
  });
}
