import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_constants.dart';
import '../../core/network/api_client.dart';
import '../../models/models.dart';
import '../../services/device_services.dart';
import '../../state/app_state.dart';
import '../../state/onboarding_state.dart';
import '../profile_mapping.dart';
import 'auth_repository.dart';

/// The signed-in person's own profile, interests, discovery preferences
/// and photos.
abstract interface class ProfileRepository {
  /// Saves the "basics" sign-up step (name, I am, want to meet, here for).
  Future<void> saveBasics(OnboardingDraft draft);

  Future<List<InterestOption>> interestCatalog();

  /// Replaces my interests with [names] from [catalog].
  Future<void> saveInterests(Set<String> names, List<InterestOption> catalog);

  Future<void> updateProfile({
    String? bio,
    bool? showNationality,
    bool? showReligion,
  });

  Future<DiscoveryFilters> filters();
  Future<void> saveFilters(DiscoveryFilters filters);

  Future<List<ProfilePhoto>> photos();

  /// Uploads straight to the media host with a signed ticket, then
  /// confirms it with the API. The photo starts in moderation.
  Future<ProfilePhoto> uploadPhoto(PickedPhoto photo);
  Future<void> deletePhoto(String id);
  Future<List<ProfilePhoto>> reorderPhotos(List<String> ids);
}

class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this._api);
  final ApiClient _api;

  @override
  Future<void> saveBasics(OnboardingDraft d) => _api.patch(
        '/me/profile',
        body: {
          'firstName': d.firstName,
          'sex': ?ProfileMapping.sexFor(d.gender),
          'seeking': ProfileMapping.sexesFor(d.wantToMeet),
          'intent': ?ProfileMapping.intentFor(d.hereFor),
        },
      );

  @override
  Future<List<InterestOption>> interestCatalog() async =>
      jsonList(await _api.get('/interests'), InterestOption.fromJson);

  @override
  Future<void> saveInterests(
    Set<String> names,
    List<InterestOption> catalog,
  ) =>
      _api.put('/me/interests', body: {
        'interestIds': [
          for (final i in catalog)
            if (names.contains(i.name)) i.id,
        ],
      });

  @override
  Future<void> updateProfile({
    String? bio,
    bool? showNationality,
    bool? showReligion,
  }) =>
      _api.patch('/me/profile', body: {
        'bio': ?bio,
        'showNationality': ?showNationality,
        'showReligion': ?showReligion,
      });

  // Nationality and religion filters aren't editable in the app yet; keep
  // whatever the server has so saving doesn't clear them.
  List<dynamic> _nationalities = const [];
  List<dynamic> _religions = const [];

  @override
  Future<DiscoveryFilters> filters() async {
    final j = await _api.get('/me/preferences') as Map<String, dynamic>;
    _nationalities = j['nationalities'] as List? ?? const [];
    _religions = j['religions'] as List? ?? const [];
    return DiscoveryFilters(
      minAge: j.integer('ageMin'),
      maxAge: j.integer('ageMax'),
      distanceKm: j.integer('maxDistanceKm'),
      showMe: ProfileMapping.showMeFor(j.strings('sexes')),
    );
  }

  @override
  Future<void> saveFilters(DiscoveryFilters f) => _api.put(
        '/me/preferences',
        body: {
          'ageMin': f.minAge,
          'ageMax': f.maxAge,
          'maxDistanceKm': f.distanceKm,
          'sexes': ProfileMapping.sexesFor(f.showMe),
          'nationalities': _nationalities,
          'religions': _religions,
        },
      );

  @override
  Future<List<ProfilePhoto>> photos() async =>
      jsonList(await _api.get('/me/photos'), ProfilePhoto.fromJson);

  @override
  Future<ProfilePhoto> uploadPhoto(PickedPhoto photo) async {
    final ticket =
        await _api.post('/me/photos/upload-signature') as Map<String, dynamic>;
    final maxBytes = ticket.intOrNull('maxBytes');
    if (maxBytes != null && photo.bytes.length > maxBytes) {
      throw ApiException(
        'That photo is too large. Pick one under '
        '${(maxBytes / 1048576).toStringAsFixed(0)} MB.',
        code: 'PHOTO_TOO_LARGE',
      );
    }
    final upload = ticket['upload'] as Map<String, dynamic>;
    final uploaded = await _api.uploadFile(
      Uri.parse(upload.str('uploadUrl')),
      fields: {
        for (final e in (upload['fields'] as Map).entries)
          '${e.key}': '${e.value}',
      },
      bytes: photo.bytes,
      filename: photo.filename,
    );
    return ProfilePhoto.fromJson(
      await _api.post(
        '/me/photos/${ticket.str('photoId')}/confirm',
        body: uploaded,
      ) as Map<String, dynamic>,
    );
  }

  @override
  Future<void> deletePhoto(String id) => _api.delete('/me/photos/$id');

  @override
  Future<List<ProfilePhoto>> reorderPhotos(List<String> ids) async => jsonList(
        await _api.put('/me/photos/order', body: {'photoIds': ids}),
        ProfilePhoto.fromJson,
      );
}

class MockProfileRepository implements ProfileRepository {
  MockProfileRepository(this._auth);

  /// The mock profile lives in the mock auth repository, so edits show up
  /// in `me()`.
  final MockAuthRepository? _auth;
  static const _latency = Duration(milliseconds: 300);

  var _filters = const DiscoveryFilters();
  var _photos = <ProfilePhoto>[
    const ProfilePhoto(id: 'p1', status: PhotoStatus.approved),
    const ProfilePhoto(id: 'p2', status: PhotoStatus.approved),
  ];
  var _next = 3;

  @override
  Future<void> saveBasics(OnboardingDraft draft) => Future.delayed(_latency);

  @override
  Future<List<InterestOption>> interestCatalog() => Future.delayed(
        _latency,
        () => [
          for (var i = 0; i < AppConstants.interests.length; i++)
            InterestOption(id: i + 1, name: AppConstants.interests[i]),
        ],
      );

  @override
  Future<void> saveInterests(
    Set<String> names,
    List<InterestOption> catalog,
  ) =>
      Future.delayed(_latency, () {
        final auth = _auth;
        if (auth != null) {
          auth.user = auth.user.copyWith(interests: names.toList());
        }
      });

  @override
  Future<void> updateProfile({
    String? bio,
    bool? showNationality,
    bool? showReligion,
  }) =>
      Future.delayed(_latency, () {
        final auth = _auth;
        if (auth == null) return;
        auth.user = auth.user.copyWith(
          bio: bio,
          showNationality: showNationality,
          showReligion: showReligion,
        );
      });

  @override
  Future<DiscoveryFilters> filters() =>
      Future.delayed(_latency, () => _filters);

  @override
  Future<void> saveFilters(DiscoveryFilters filters) =>
      Future.delayed(_latency, () => _filters = filters);

  @override
  Future<List<ProfilePhoto>> photos() =>
      Future.delayed(_latency, () => List.of(_photos));

  @override
  Future<ProfilePhoto> uploadPhoto(PickedPhoto photo) =>
      Future.delayed(_latency, () {
        final p = ProfilePhoto(id: 'p${_next++}', status: PhotoStatus.pending);
        _photos = [..._photos, p];
        return p;
      });

  @override
  Future<void> deletePhoto(String id) => Future.delayed(
        _latency,
        () => _photos = [
          for (final p in _photos)
            if (p.id != id) p,
        ],
      );

  @override
  Future<List<ProfilePhoto>> reorderPhotos(List<String> ids) =>
      Future.delayed(_latency, () {
        final byId = {for (final p in _photos) p.id: p};
        return _photos = [for (final id in ids) ?byId[id]];
      });
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (!config.useMockBackend) {
    return ApiProfileRepository(ref.watch(apiClientProvider));
  }
  final auth = ref.watch(authRepositoryProvider);
  return MockProfileRepository(auth is MockAuthRepository ? auth : null);
});
