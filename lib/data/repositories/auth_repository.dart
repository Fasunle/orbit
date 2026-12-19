import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/device/device_identity.dart';
import '../../core/network/api_client.dart';
import '../../core/network/token_store.dart';
import '../../models/models.dart';
import '../../state/onboarding_state.dart';
import '../mock_data.dart';

/// Sign-in, the signed-in profile, and account lifecycle. Implementations
/// store the session tokens themselves.
abstract interface class AuthRepository {
  /// Sends a 6-digit code by SMS.
  Future<void> sendCode(String phoneNumber);

  /// Checks the code. Throws [ApiException] when it is wrong or expired.
  Future<AuthResult> verifyCode(String phoneNumber, String code);

  Future<AuthResult> signInWithApple();
  Future<AuthResult> signInWithGoogle();

  /// Creates the account for a verified phone or social login. The API
  /// checks the age (18+) in the device's time zone.
  Future<UserProfile> signup(PendingSignup pending, DateTime birthday);

  /// The person the stored token belongs to.
  Future<UserProfile> me();

  /// Called on the last sign-up step. Returns the profile, which must now
  /// be complete; throws [ApiException] saying what is missing otherwise.
  Future<UserProfile> completeOnboarding(OnboardingDraft draft);

  Future<void> signOut();
  Future<void> deleteAccount({String? reason});
}

/// `YYYY-MM-DD` for a calendar date picked on the device.
String localDateString(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

class ApiAuthRepository implements AuthRepository {
  const ApiAuthRepository(this._api, this._tokens, this._device);
  final ApiClient _api;
  final TokenStore _tokens;
  final DeviceIdentity _device;

  @override
  Future<void> sendCode(String phoneNumber) => _api.post(
        '/auth/otp/request',
        body: {'phone': phoneNumber},
        auth: false,
      );

  @override
  Future<AuthResult> verifyCode(String phoneNumber, String code) async =>
      _result(
        await _api.post(
          '/auth/otp/verify',
          body: {
            'phone': phoneNumber,
            'code': code,
            'deviceId': await _device.deviceId(),
          },
          auth: false,
        ),
      );

  // The native Apple/Google SDKs produce the `idToken` that
  // `POST /auth/apple` and `POST /auth/google` expect; wire them here once
  // those packages are added.
  @override
  Future<AuthResult> signInWithApple() => throw const ApiException(
        'Sign in with Apple is not available yet. Use your phone number.',
      );

  @override
  Future<AuthResult> signInWithGoogle() => throw const ApiException(
        'Sign in with Google is not available yet. Use your phone number.',
      );

  @override
  Future<UserProfile> signup(PendingSignup pending, DateTime birthday) async {
    final result = await _result(
      await _api.post(
        '/auth/signup',
        body: {
          'signupToken': pending.signupToken,
          'dateOfBirth': localDateString(birthday),
          'termsVersion': pending.termsVersion,
          'privacyVersion': pending.privacyVersion,
          'deviceId': await _device.deviceId(),
        },
        auth: false,
      ),
    );
    final user = result.user;
    if (user == null) {
      throw const ApiException('Sign-up did not finish. Try again.');
    }
    return user;
  }

  /// Stores the tokens of a `signed_in` result and loads the profile.
  Future<AuthResult> _result(dynamic body) async {
    final j = body as Map<String, dynamic>;
    if (j['status'] == 'signup_required') {
      return AuthResult.signupRequired(AuthResult.pendingFromJson(j));
    }
    await _tokens.write(
      AuthTokens.fromJson(j['session'] as Map<String, dynamic>),
    );
    return AuthResult.signedIn(await me());
  }

  @override
  Future<UserProfile> me() async {
    final results = await Future.wait([
      _api.get('/me/profile'),
      _api.get('/me/photos'),
    ]);
    final photos = jsonList(results[1], ProfilePhoto.fromJson);
    return UserProfile.fromProfileJson(
      results[0] as Map<String, dynamic>,
      usablePhotoCount: photos.where((p) => p.usable).length,
    );
  }

  @override
  Future<UserProfile> completeOnboarding(OnboardingDraft draft) async {
    // Each step already saved its part; this re-reads the result.
    final user = await me();
    if (!user.onboarded) {
      throw const ApiException(
        'Your profile is missing something. Check your basics, at least 3 '
        'interests and at least 3 photos.',
      );
    }
    return user;
  }

  @override
  Future<void> signOut() async {
    final tokens = await _tokens.read();
    await _api.post(
      '/auth/logout',
      body: {'refreshToken': ?tokens?.refreshToken},
    );
  }

  @override
  Future<void> deleteAccount({String? reason}) => throw const ApiException(
        "Account deletion isn't available in the app yet. Contact support "
        'to delete your account.',
      );
}

class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._tokens);
  final TokenStore _tokens;

  static const _latency = Duration(milliseconds: 350);
  static const _mockTokens = AuthTokens(
    accessToken: 'mock-token',
    refreshToken: 'mock-refresh',
  );

  /// The mock account. The mock profile repository edits it too.
  UserProfile user = UserProfile(
    id: 'me',
    firstName: MockData.firstName,
    coinBalance: MockData.coinBalance,
    onboarded: false,
    phone: MockData.phoneNumber,
    handle: 'kemi',
    age: 29,
    bio: 'Product designer who cooks too much jollof for one. Looking for '
        'people to try new spots with.',
    interests: MockData.myInterests.toList(),
    nationality: 'NG',
    religion: 'christianity',
    showNationality: true,
    showReligion: true,
  );

  Future<AuthResult> _signIn() => Future.delayed(_latency, () async {
        await _tokens.write(_mockTokens);
        return AuthResult.signedIn(user);
      });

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
  Future<UserProfile> signup(PendingSignup pending, DateTime birthday) =>
      _signIn().then((r) => r.user!);

  @override
  Future<UserProfile> me() => Future.delayed(_latency, () => user);

  @override
  Future<UserProfile> completeOnboarding(OnboardingDraft draft) =>
      Future.delayed(_latency, () {
        return user = user.copyWith(
          firstName: draft.firstName,
          interests: draft.interests.toList(),
          onboarded: true,
        );
      });

  @override
  Future<void> signOut() => Future.delayed(_latency);

  @override
  Future<void> deleteAccount({String? reason}) =>
      Future.delayed(_latency, () {
        user = user.copyWith(onboarded: false);
      });
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  final tokens = ref.watch(tokenStoreProvider);
  return config.useMockBackend
      ? MockAuthRepository(tokens)
      : ApiAuthRepository(
          ref.watch(apiClientProvider),
          tokens,
          ref.watch(deviceIdentityProvider),
        );
});
