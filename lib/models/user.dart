import 'json.dart';

/// The signed-in person.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.firstName,
    required this.coinBalance,
    required this.onboarded,
    this.phone,
    this.handle,
  });

  final String id;
  final String firstName;
  final int coinBalance;

  /// False until sign-up (profile, photos, selfie, location) is finished.
  final bool onboarded;
  final String? phone;

  /// Public profile link handle, as in `orbit.app/p/<handle>`.
  final String? handle;

  UserProfile copyWith({
    String? firstName,
    int? coinBalance,
    bool? onboarded,
  }) =>
      UserProfile(
        id: id,
        firstName: firstName ?? this.firstName,
        coinBalance: coinBalance ?? this.coinBalance,
        onboarded: onboarded ?? this.onboarded,
        phone: phone,
        handle: handle,
      );

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        id: j.str('id'),
        firstName: j.strOr('firstName', ''),
        coinBalance: j.intOr('coinBalance', 0),
        onboarded: j.boolOr('onboarded', false),
        phone: j['phone'] as String?,
        handle: j['handle'] as String?,
      );
}

/// What sign-in returns.
class AuthResult {
  const AuthResult({required this.token, required this.user});

  final String token;
  final UserProfile user;

  factory AuthResult.fromJson(Map<String, dynamic> j) => AuthResult(
        token: j.str('token'),
        user: UserProfile.fromJson(j['user'] as Map<String, dynamic>),
      );
}
