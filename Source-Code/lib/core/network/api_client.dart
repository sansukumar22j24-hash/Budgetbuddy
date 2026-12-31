import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../errors/app_exception.dart';

typedef TokenReader = Future<String?> Function();
typedef UnauthorizedHandler = Future<void> Function();

/// REST API client speaking JSON with FastAPI and mapping errors cleanly.
class ApiClient {
  ApiClient({
    String? baseUrl,
    http.Client? httpClient,
    this._readToken,
    this._onUnauthorized,
    Duration? timeout,
  })  : _baseUrl = (baseUrl ?? AppConfig.apiBaseUrl).replaceAll(RegExp(r'/+$'), ''),
        _httpClient = httpClient ?? http.Client(),
        _timeout = timeout ?? AppConfig.apiTimeout;

  final String _baseUrl;
  final http.Client _httpClient;
  final TokenReader? _readToken;
  final UnauthorizedHandler? _onUnauthorized;
  final Duration _timeout;

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$normalizedPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: queryParameters);
  }

  Future<Map<String, String>> _buildHeaders({bool includeAuth = true}) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (includeAuth && _readToken != null) {
      final token = await _readToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    bool includeAuth = true,
  }) async {
    final uri = _buildUri(path, queryParameters);
    final headers = await _buildHeaders(includeAuth: includeAuth);
    return _execute(
      () => _httpClient.get(uri, headers: headers),
      includeAuth: includeAuth,
    );
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Object? body,
    bool includeAuth = true,
  }) async {
    final uri = _buildUri(path);
    final headers = await _buildHeaders(includeAuth: includeAuth);
    return _execute(
      () => _httpClient.post(
        uri,
        headers: headers,
        body: body == null ? null : jsonEncode(body),
      ),
      includeAuth: includeAuth,
    );
  }

  Future<Map<String, dynamic>> putJson(
    String path, {
    Object? body,
    bool includeAuth = true,
  }) async {
    final uri = _buildUri(path);
    final headers = await _buildHeaders(includeAuth: includeAuth);
    return _execute(
      () => _httpClient.put(
        uri,
        headers: headers,
        body: body == null ? null : jsonEncode(body),
      ),
      includeAuth: includeAuth,
    );
  }

  Future<Map<String, dynamic>> deleteJson(
    String path, {
    bool includeAuth = true,
  }) async {
    final uri = _buildUri(path);
    final headers = await _buildHeaders(includeAuth: includeAuth);
    return _execute(
      () => _httpClient.delete(uri, headers: headers),
      includeAuth: includeAuth,
    );
  }

  Future<Map<String, dynamic>> _execute(
    Future<http.Response> Function() requestFn, {
    required bool includeAuth,
  }) async {
    try {
      final response = await requestFn().timeout(_timeout);
      return await _decodeResponse(response, includeAuth: includeAuth);
    } on TimeoutException {
      throw const NetworkException(
        'Request timed out. Please check that the SpendWise backend is running.',
        code: 'TIMEOUT',
      );
    } on AppException {
      rethrow;
    } on Exception {
      throw const NetworkException(
        'Unable to reach the SpendWise server. Please verify your connection.',
      );
    }
  }

  Future<Map<String, dynamic>> _decodeResponse(
    http.Response response, {
    required bool includeAuth,
  }) async {
    Map<String, dynamic>? decoded;
    if (response.body.isNotEmpty) {
      final dynamic raw = jsonDecode(response.body);
      if (raw is Map<String, dynamic>) {
        decoded = raw;
      } else {
        throw const ApiException('Unexpected response format from server.');
      }
    }

    final statusCode = response.statusCode;
    if (statusCode >= 200 && statusCode < 300) {
      return decoded ?? <String, dynamic>{};
    }

    final errorObj = decoded?['error'];
    var message = errorObj is Map<String, dynamic> && errorObj['message'] != null
        ? errorObj['message'].toString()
        : (decoded?['detail']?.toString() ?? 'Request failed ($statusCode).');
    final code = errorObj is Map<String, dynamic> ? errorObj['code']?.toString() : null;

    if (statusCode == 422 && errorObj is Map<String, dynamic>) {
      final details = errorObj['details'];
      if (details is List && details.isNotEmpty) {
        final first = details.first;
        if (first is Map<String, dynamic> && first['msg'] != null) {
          final rawMsg = first['msg'].toString();
          message = rawMsg.replaceFirst(RegExp(r'^Value error,\s*'), '');
        }
      }
    }

    if (statusCode == 401) {
      if (includeAuth && _onUnauthorized != null) {
        await _onUnauthorized();
      }
      throw AuthException(message, code: code ?? 'UNAUTHORIZED', statusCode: statusCode);
    }
    if (statusCode == 422) {
      throw ValidationException(
        message,
        code: code ?? 'VALIDATION_ERROR',
        statusCode: statusCode,
      );
    }
    throw ApiException(message, code: code ?? 'API_ERROR', statusCode: statusCode);
  }

  void dispose() {
    _httpClient.close();
  }
}
