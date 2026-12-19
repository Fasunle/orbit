import 'json.dart';

/// Photos needed before a profile can go live.
const requiredPhotoCount = 3;

/// Interests a profile needs (the API enforces 3 to 10).
const requiredInterestCount = 3;

/// The signed-in person.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.firstName,
    required this.coinBalance,
    required this.onboarded,
    this.phone,
    this.handle,
    this.age,
    this.bio,
    this.verified = false,
    this.interests = const [],
    this.nationality,
    this.religion,
    this.showNationality = false,
    this.showReligion = false,
    this.timeZone,
  });

  final String id;
  final String firstName;
  final int coinBalance;

  /// False until sign-up (profile, interests, photos) is finished.
  final bool onboarded;
  final String? phone;

  /// Public profile link handle, as in `orbit.app/p/<handle>`.
  final String? handle;
  final int? age;
  final String? bio;
  final bool verified;

  /// Interest names, as shown on chips.
  final List<String> interests;

  /// ISO 3166-1 alpha-2 code, e.g. `NG`.
  final String? nationality;

  /// `christianity`, `islam`, `traditional`, `other` or `none`.
  final String? religion;
  final bool showNationality;
  final bool showReligion;

  /// IANA zone the server uses for this account's calendar logic.
  final String? timeZone;

  UserProfile copyWith({
    String? firstName,
    int? coinBalance,
    bool? onboarded,
    String? bio,
    List<String>? interests,
    bool? showNationality,
    bool? showReligion,
  }) =>
      UserProfile(
        id: id,
        firstName: firstName ?? this.firstName,
        coinBalance: coinBalance ?? this.coinBalance,
        onboarded: onboarded ?? this.onboarded,
        phone: phone,
        handle: handle,
        age: age,
        bio: bio ?? this.bio,
        verified: verified,
        interests: interests ?? this.interests,
        nationality: nationality,
        religion: religion,
        showNationality: showNationality ?? this.showNationality,
        showReligion: showReligion ?? this.showReligion,
        timeZone: timeZone,
      );

  /// From `GET /me/profile`, plus the number of usable photos from
  /// `GET /me/photos` (the profile response doesn't carry photos).
  ///
  /// The API has no "onboarded" flag, so it is derived from what sign-up
  /// collects: a name, who to meet, why they're here, 3+ interests and 3+
  /// photos that weren't rejected.
  factory UserProfile.fromProfileJson(
    Map<String, dynamic> j, {
    required int usablePhotoCount,
    int coinBalance = 0,
  }) {
    final interests = j.objects('interests');
    final firstName = j['firstName'] as String?;
    final onboarded = (firstName?.isNotEmpty ?? false) &&
        j.strings('seeking').isNotEmpty &&
        j['intent'] is String &&
        interests.length >= requiredInterestCount &&
        usablePhotoCount >= requiredPhotoCount;
    return UserProfile(
      id: j.str('userId'),
      firstName: firstName ?? '',
      coinBalance: coinBalance,
      onboarded: onboarded,
      age: j.intOrNull('age'),
      bio: j['bio'] as String?,
      verified: j.boolOr('verified', false),
      interests: [for (final i in interests) i.str('name')],
      nationality: j['nationality'] as String?,
      religion: j['religion'] as String?,
      showNationality: j.boolOr('showNationality', false),
      showReligion: j.boolOr('showReligion', false),
      timeZone: j['timeZone'] as String?,
    );
  }
}

/// A verified phone or social login with no account yet. Sign-up
/// (`POST /auth/signup`) needs this token and the date of birth.
class PendingSignup {
  const PendingSignup({
    required this.signupToken,
    required this.termsVersion,
    required this.privacyVersion,
  });

  final String signupToken;
  final String termsVersion;
  final String privacyVersion;
}

/// What sign-in returns: either a signed-in [user], or a [signup] to
/// finish once the person has entered their birthday.
class AuthResult {
  const AuthResult.signedIn(UserProfile this.user) : signup = null;
  const AuthResult.signupRequired(PendingSignup this.signup) : user = null;

  final UserProfile? user;
  final PendingSignup? signup;

  bool get needsSignup => signup != null;

  /// From an `AuthResult` body when `status` is `signup_required`.
  static PendingSignup pendingFromJson(Map<String, dynamic> j) => PendingSignup(
        signupToken: j.str('signupToken'),
        termsVersion: j.str('termsVersion'),
        privacyVersion: j.str('privacyVersion'),
      );
}

/// One entry of the interest catalogue (`GET /interests`).
class InterestOption {
  const InterestOption({required this.id, required this.name, this.emoji});

  final int id;
  final String name;
  final String? emoji;

  factory InterestOption.fromJson(Map<String, dynamic> j) => InterestOption(
        id: j.integer('id'),
        name: j.str('name'),
        emoji: j['emoji'] as String?,
      );
}

enum PhotoStatus { pending, inReview, approved, rejected }

/// One of my profile photos (`GET /me/photos`).
class ProfilePhoto {
  const ProfilePhoto({
    required this.id,
    required this.status,
    this.thumbUrl,
    this.displayUrl,
    this.rejectionReason,
  });

  final String id;
  final PhotoStatus status;

  /// Signed URLs; null for mock photos.
  final String? thumbUrl;
  final String? displayUrl;
  final String? rejectionReason;

  bool get usable => status != PhotoStatus.rejected;

  factory ProfilePhoto.fromJson(Map<String, dynamic> j) {
    final urls = j['urls'] as Map<String, dynamic>?;
    return ProfilePhoto(
      id: j.str('id'),
      status: switch (j['status']) {
        'approved' => PhotoStatus.approved,
        'rejected' => PhotoStatus.rejected,
        'in_review' => PhotoStatus.inReview,
        _ => PhotoStatus.pending,
      },
      thumbUrl: urls?['thumb'] as String?,
      displayUrl: urls?['display'] as String?,
      rejectionReason: j['rejectionReason'] as String?,
    );
  }
}
