import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Build-time configuration, set with `--dart-define`:
///
/// ```
/// flutter run --dart-define=API_BASE_URL=https://api.orbit.example/v1
/// flutter build apk --dart-define=API_BASE_URL=https://api.orbit.example/v1
/// ```
///
/// With no `API_BASE_URL` the app runs on the in-app mock backend, so every
/// screen works before the API exists. Setting it switches every repository
/// to the real HTTP implementation; no screen code changes.
class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.environment,
    this.requestTimeout = const Duration(seconds: 20),
  });

  factory AppConfig.fromEnvironment() => const AppConfig(
        apiBaseUrl: String.fromEnvironment('API_BASE_URL'),
        environment: String.fromEnvironment(
          'ORBIT_ENV',
          defaultValue: kReleaseMode ? 'production' : 'development',
        ),
      );

  /// Empty means "use the mock backend".
  final String apiBaseUrl;

  /// `development`, `staging` or `production`.
  final String environment;
  final Duration requestTimeout;

  bool get useMockBackend => apiBaseUrl.isEmpty;

  /// Developer tools (the screen gallery) are only reachable in debug builds.
  bool get showDevTools => kDebugMode;
}

final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(),
);
