import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../device/device_identity.dart';
import 'token_store.dart';

/// A failed API call, with a message that is safe to show to people.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.code, this.details});

  final String message;
  final int? statusCode;

  /// Machine-readable error code from the API body (`OTP_INVALID`,
  /// `UNDERAGE`...). Switch on this, never on [message].
  final String? code;
  final Object? details;

  bool get isUnauthorized => statusCode == 401;
  bool get isOffline => statusCode == null;

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

/// JSON-over-HTTP client for the ORBIT API.
///
/// * Adds the bearer token, `X-Time-Zone` and JSON headers.
/// * When the access token has expired (401), rotates it once with the
///   refresh token and retries. If that fails the tokens are cleared and
///   [sessionExpired] fires so the app can return to Welcome.
/// * Turns failures into [ApiException]. Error body:
///   `{"error": {"code", "message", "details"}}`.
class ApiClient {
  ApiClient({
    required this.config,
    required this.tokens,
    required this.device,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final AppConfig config;
  final TokenStore tokens;
  final DeviceIdentity device;
  final http.Client _http;

  final _expired = StreamController<void>.broadcast();
  Future<AuthTokens?>? _refreshing;

  /// Fires when the session can no longer be renewed.
  Stream<void> get sessionExpired => _expired.stream;

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body, bool auth = true}) =>
      _send('POST', path, body: body, auth: auth);

  Future<dynamic> put(String path, {Object? body}) =>
      _send('PUT', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Uri _uri(String path, Map<String, String>? query) {
    final base = Uri.parse(config.apiBaseUrl);
    return base.replace(
      path: '${base.path}/$path'.replaceAll(RegExp('/+'), '/'),
      queryParameters: query,
    );
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool auth = true,
  }) async {
    final session = auth ? await tokens.read() : null;
    var response = await _attempt(method, path, query, body, session);

    if (response.statusCode == 401 && session != null) {
      final renewed = await _refresh(session);
      if (renewed != null) {
        response = await _attempt(method, path, query, body, renewed);
      }
    }

    final decoded = response.body.isEmpty ? null : _tryDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    throw _errorFrom(response.statusCode, decoded);
  }

  Future<http.Response> _attempt(
    String method,
    String path,
    Map<String, String>? query,
    Object? body,
    AuthTokens? session,
  ) async {
    final zone = await device.timeZone();
    final request = http.Request(method, _uri(path, query))
      ..headers.addAll({
        'Accept': 'application/json',
        if (body != null) 'Content-Type': 'application/json',
        if (session != null) 'Authorization': 'Bearer ${session.accessToken}',
        'X-Time-Zone': ?zone,
      });
    if (body != null) request.body = jsonEncode(body);
    return _run(() => _http.send(request), config.requestTimeout);
  }

  /// One refresh at a time: parallel 401s share the same rotation, since a
  /// refresh token can only be used once.
  Future<AuthTokens?> _refresh(AuthTokens stale) {
    return _refreshing ??= () async {
      try {
        // Another call may already have rotated the tokens.
        final current = await tokens.read();
        if (current != null && current.accessToken != stale.accessToken) {
          return current;
        }
        final response = await _attempt(
          'POST',
          '/auth/refresh',
          null,
          {'refreshToken': stale.refreshToken},
          null,
        );
        if (response.statusCode >= 200 && response.statusCode < 300) {
          final next = AuthTokens.fromJson(
            jsonDecode(response.body) as Map<String, dynamic>,
          );
          await tokens.write(next);
          return next;
        }
        if (response.statusCode >= 400 && response.statusCode < 500) {
          await tokens.clear();
          _expired.add(null);
        }
        return null;
      } finally {
        _refreshing = null;
      }
    }();
  }

  /// Multipart upload to a third-party URL (signed Cloudinary uploads). No
  /// ORBIT headers or tokens are sent.
  Future<Map<String, dynamic>> uploadFile(
    Uri url, {
    required Map<String, String> fields,
    required List<int> bytes,
    required String filename,
  }) async {
    final request = http.MultipartRequest('POST', url)
      ..fields.addAll(fields)
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
    final response = await _run(
      () => _http.send(request),
      const Duration(minutes: 2),
    );
    final decoded = _tryDecode(response.body);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw ApiException(
      "The photo didn't upload. Try again.",
      statusCode: response.statusCode,
      code: 'UPLOAD_FAILED',
    );
  }

  static Future<http.Response> _run(
    Future<http.StreamedResponse> Function() send,
    Duration timeout,
  ) async {
    try {
      return await http.Response.fromStream(await send().timeout(timeout));
    } on TimeoutException {
      throw const ApiException('The connection timed out. Try again.');
    } on http.ClientException {
      throw const ApiException("You're offline. Check your connection.");
    }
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
    Object? details;
    if (body is Map) {
      final error = body['error'];
      if (error is Map) {
        message = error['message'] as String?;
        code = error['code'] as String?;
        details = error['details'];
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
    return ApiException(
      message,
      statusCode: status,
      code: code,
      details: details,
    );
  }

  void close() {
    _expired.close();
    _http.close();
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    config: ref.watch(appConfigProvider),
    tokens: ref.watch(tokenStoreProvider),
    device: ref.watch(deviceIdentityProvider),
  );
  ref.onDispose(client.close);
  return client;
});
