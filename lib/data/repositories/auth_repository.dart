import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../models/models.dart';
import '../../state/onboarding_state.dart';
import '../mock_data.dart';

/// Sign-in, the signed-in profile, and account lifecycle.
abstract interface class AuthRepository {
  /// Sends a 6-digit code by SMS.
  Future<void> sendCode(String phoneNumber);

  /// Checks the code. Throws [ApiException] when it is wrong or expired.
  Future<AuthResult> verifyCode(String phoneNumber, String code);

  Future<AuthResult> signInWithApple();
  Future<AuthResult> signInWithGoogle();

  /// The person the stored token belongs to.
  Future<UserProfile> me();

  /// Saves the sign-up answers and marks the account as onboarded.
  Future<UserProfile> completeOnboarding(OnboardingDraft draft);

  Future<void> signOut();
  Future<void> deleteAccount({String? reason});
}

/// Endpoints this app expects. Adjust paths here if the backend differs.
class ApiAuthRepository implements AuthRepository {
  const ApiAuthRepository(this._api);
  final ApiClient _api;

  @override
  Future<void> sendCode(String phoneNumber) =>
      _api.post('/auth/otp', body: {'phone': phoneNumber});

  @override
  Future<AuthResult> verifyCode(String phoneNumber, String code) async =>
      AuthResult.fromJson(
        await _api.post(
          '/auth/otp/verify',
          body: {'phone': phoneNumber, 'code': code},
        ),
      );

  // Native Apple/Google sign-in SDKs produce an identity token; send it here
  // once they are added.
  @override
  Future<AuthResult> signInWithApple() => throw const ApiException(
        'Sign in with Apple is not available yet.',
      );

  @override
  Future<AuthResult> signInWithGoogle() => throw const ApiException(
        'Sign in with Google is not available yet.',
      );

  @override
  Future<UserProfile> me() async =>
      UserProfile.fromJson(await _api.get('/me'));

  @override
  Future<UserProfile> completeOnboarding(OnboardingDraft d) async =>
      UserProfile.fromJson(
        await _api.patch('/me/onboarding', body: {
          'firstName': d.firstName,
          'birthday': d.birthday.toIso8601String().substring(0, 10),
          'gender': d.gender,
          'wantToMeet': d.wantToMeet,
          'hereFor': d.hereFor.toList(),
          'interests': d.interests.toList(),
        }),
      );

  @override
  Future<void> signOut() => _api.post('/auth/logout');

  @override
  Future<void> deleteAccount({String? reason}) =>
      _api.post('/me/delete', body: {'reason': ?reason});
}

class MockAuthRepository implements AuthRepository {
  static const _latency = Duration(milliseconds: 350);

  UserProfile _user = const UserProfile(
    id: 'me',
    firstName: MockData.firstName,
    coinBalance: MockData.coinBalance,
    onboarded: false,
    phone: MockData.phoneNumber,
    handle: 'kemi',
  );

  Future<AuthResult> _signIn() => Future.delayed(
        _latency,
        () => AuthResult(token: 'mock-token', user: _user),
      );

  @override
  Future<void> sendCode(String phoneNumber) => Future.delayed(_latency);

  @override
  Future<AuthResult> verifyCode(String phoneNumber, String code) {
    if (code.length != 6) {
      return Future.error(
        const ApiException('Enter all 6 digits of the code.'),
      );
    }
    return _signIn();
  }

  @override
  Future<AuthResult> signInWithApple() => _signIn();

  @override
  Future<AuthResult> signInWithGoogle() => _signIn();

  @override
  Future<UserProfile> me() => Future.delayed(_latency, () => _user);

  @override
  Future<UserProfile> completeOnboarding(OnboardingDraft draft) =>
      Future.delayed(_latency, () {
        return _user = _user.copyWith(
          firstName: draft.firstName,
          onboarded: true,
        );
      });

  @override
  Future<void> signOut() => Future.delayed(_latency);

  @override
  Future<void> deleteAccount({String? reason}) =>
      Future.delayed(_latency, () {
        _user = _user.copyWith(onboarded: false);
      });
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  return config.useMockBackend
      ? MockAuthRepository()
      : ApiAuthRepository(ref.watch(apiClientProvider));
});
