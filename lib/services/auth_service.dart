import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sign-in. No real calls yet: the app uses [MockAuthService].
abstract interface class AuthService {
  /// Sends a 6-digit code by SMS.
  Future<void> sendCode(String phoneNumber);

  /// Returns true when [code] is accepted.
  Future<bool> verifyCode(String code);

  Future<void> signInWithApple();
  Future<void> signInWithGoogle();
}

class MockAuthService implements AuthService {
  const MockAuthService();

  static const _latency = Duration(milliseconds: 300);

  @override
  Future<void> sendCode(String phoneNumber) => Future.delayed(_latency);

  @override
  Future<bool> verifyCode(String code) =>
      Future.delayed(_latency, () => true);

  @override
  Future<void> signInWithApple() => Future.delayed(_latency);

  @override
  Future<void> signInWithGoogle() => Future.delayed(_latency);
}

final authServiceProvider = Provider<AuthService>(
  (ref) => const MockAuthService(),
);
