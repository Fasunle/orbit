import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'token_store.dart';

/// A failed API call, with a message that is safe to show to people.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;

  /// Machine-readable error code from the API body, when there is one.
  final String? code;

  bool get isUnauthorized => statusCode == 401;
  bool get isOffline => statusCode == null;

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

/// Thin JSON-over-HTTP client. Adds the bearer token, applies the timeout,
/// decodes JSON and turns failures into [ApiException].
///
/// Expected error body: `{"error": {"code": "...", "message": "..."}}` or
/// `{"message": "..."}`. Anything else falls back to a generic message.
class ApiClient {
  ApiClient({
    required this.config,
    required this.tokens,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final AppConfig config;
  final TokenStore tokens;
  final http.Client _http;

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    final base = Uri.parse(config.apiBaseUrl);
    final uri = base.replace(
      path: '${base.path}$path'.replaceAll('//', '/'),
      queryParameters: query,
    );
    final token = await tokens.read();
    final request = http.Request(method, uri)
      ..headers.addAll({
        'Accept': 'application/json',
        if (body != null) 'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      });
    if (body != null) request.body = jsonEncode(body);

    final http.Response response;
    try {
      final streamed =
          await _http.send(request).timeout(config.requestTimeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const ApiException('The connection timed out. Try again.');
    } on http.ClientException {
      throw const ApiException("You're offline. Check your connection.");
    }

    final decoded = response.body.isEmpty ? null : _tryDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    throw _errorFrom(response.statusCode, decoded);
  }

  static dynamic _tryDecode(String body) {
    try {
      return jsonDecode(body);
    } on FormatException {
      return null;
    }
  }

  static ApiException _errorFrom(int status, dynamic body) {
    String? message;
    String? code;
    if (body is Map) {
      final error = body['error'];
      if (error is Map) {
        message = error['message'] as String?;
        code = error['code'] as String?;
      }
      message ??= body['message'] as String?;
    }
    message ??= switch (status) {
      401 => 'Your session has ended. Please sign in again.',
      403 => "You don't have access to that.",
      404 => "We couldn't find that.",
      429 => 'Too many tries. Wait a moment and try again.',
      >= 500 => 'Something went wrong on our side. Try again.',
      _ => 'Something went wrong. Try again.',
    };
    return ApiException(message, statusCode: status, code: code);
  }

  void close() => _http.close();
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    config: ref.watch(appConfigProvider),
    tokens: ref.watch(tokenStoreProvider),
  );
  ref.onDispose(client.close);
  return client;
});
