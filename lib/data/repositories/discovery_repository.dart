import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../mock_data.dart';

/// Discover deck, nearby radar and single profiles.
abstract interface class DiscoveryRepository {
  Future<List<Person>> deck(DiscoveryFilters filters);
  Future<List<PersonSummary>> nearby();
  Future<Person> person(String id);

  Future<void> pass(String personId);
  Future<void> saveForLater(String personId);
}

class ApiDiscoveryRepository implements DiscoveryRepository {
  const ApiDiscoveryRepository(this._api);
  final ApiClient _api;

  @override
  Future<List<Person>> deck(DiscoveryFilters f) async => jsonList(
        await _api.get('/discover', query: {
          'minAge': '${f.minAge}',
          'maxAge': '${f.maxAge}',
          'distanceKm': '${f.distanceKm}',
          'showMe': f.showMe,
          'lookingFor': f.lookingFor.join(','),
        }),
        Person.fromJson,
      );

  @override
  Future<List<PersonSummary>> nearby() async =>
      jsonList(await _api.get('/discover/nearby'), PersonSummary.fromJson);

  @override
  Future<Person> person(String id) async =>
      Person.fromJson(await _api.get('/people/$id'));

  @override
  Future<void> pass(String personId) =>
      _api.post('/discover/$personId/pass');

  @override
  Future<void> saveForLater(String personId) =>
      _api.post('/discover/$personId/save');
}

class MockDiscoveryRepository implements DiscoveryRepository {
  static const _latency = Duration(milliseconds: 450);
  final _seen = <String>{};

  @override
  Future<List<Person>> deck(DiscoveryFilters filters) => Future.delayed(
        _latency,
        () {
          // Once everyone has been seen, a new fetch starts over, as if
          // new people had joined.
          if (MockData.deck.every((p) => _seen.contains(p.id))) _seen.clear();
          return [
            for (final p in MockData.deck)
              if (!_seen.contains(p.id)) p,
          ];
        },
      );

  @override
  Future<List<PersonSummary>> nearby() =>
      Future.delayed(_latency, () => MockData.nearby);

  @override
  Future<Person> person(String id) =>
      Future.delayed(_latency ~/ 2, () => _lookup(id));

  /// Deck people have full profiles; people from the other lists get a
  /// plausible one built from their summary.
  static Person _lookup(String id) {
    for (final p in MockData.deck) {
      if (p.id == id) return p;
    }
    final summaries = [
      ...MockData.connected,
      ...MockData.requests,
      ...MockData.sent,
      ...MockData.nearby,
    ];
    final s = summaries.firstWhere(
      (s) => s.id == id,
      orElse: () => summaries.first,
    );
    return Person(
      id: s.id,
      name: s.name,
      age: s.age ?? 27,
      job: 'Creative',
      area: 'Lekki',
      city: 'Lekki, Lagos',
      distanceKm: s.distanceKm ?? 4,
      palette: s.palette,
      online: s.online,
      bio: 'Good food, better conversation.',
      lookingFor: 'Friendship',
      nationality: 'Nigerian',
      religion: 'Christian',
      languages: 'English',
      interests: const ['Afrobeats', 'Food spots', 'Travel'],
      sharedCount: 2,
    );
  }

  @override
  Future<void> pass(String personId) async => _seen.add(personId);

  @override
  Future<void> saveForLater(String personId) async => _seen.add(personId);
}

final discoveryRepositoryProvider = Provider<DiscoveryRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  return config.useMockBackend
      ? MockDiscoveryRepository()
      : ApiDiscoveryRepository(ref.watch(apiClientProvider));
});
