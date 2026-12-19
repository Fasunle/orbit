import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_client.dart';
import '../data/repositories/profile_repository.dart';
import 'session.dart';

/// Coin balance shared by every screen that shows the gold chip. Starts
/// from the signed-in profile; [set] applies balances the server returns.
class CoinController extends Notifier<int> {
  @override
  int build() => ref.watch(
        sessionProvider.select((s) => s.value?.user?.coinBalance ?? 0),
      );

  void set(int balance) => state = balance;

  /// Spends [amount]; returns false (and changes nothing) when short.
  bool spend(int amount) {
    if (state < amount) return false;
    state -= amount;
    return true;
  }

  void add(int amount) => state += amount;
}

final coinsProvider = NotifierProvider<CoinController, int>(
  CoinController.new,
);

/// Discovery filters (Filters.dc.html). Age, distance and "show me" are the
/// account's discovery preferences on the server; "looking for" is local.
class DiscoveryFilters {
  const DiscoveryFilters({
    this.minAge = 24,
    this.maxAge = 34,
    this.distanceKm = 15,
    this.showMe = 'Women',
    this.lookingFor = const {'Friendship', 'Dating'},
  });

  final int minAge;
  final int maxAge;
  final int distanceKm;
  final String showMe;
  final Set<String> lookingFor;

  DiscoveryFilters copyWith({
    int? minAge,
    int? maxAge,
    int? distanceKm,
    String? showMe,
    Set<String>? lookingFor,
  }) =>
      DiscoveryFilters(
        minAge: minAge ?? this.minAge,
        maxAge: maxAge ?? this.maxAge,
        distanceKm: distanceKm ?? this.distanceKm,
        showMe: showMe ?? this.showMe,
        lookingFor: lookingFor ?? this.lookingFor,
      );
}

/// Starts from defaults, then loads the saved preferences once someone is
/// signed in. Edits stay local until [save].
class FiltersController extends Notifier<DiscoveryFilters> {
  ProfileRepository get _repo => ref.read(profileRepositoryProvider);

  @override
  DiscoveryFilters build() {
    final signedIn = ref.watch(
      sessionProvider.select((s) => s.value?.user != null),
    );
    if (signedIn) _load();
    return const DiscoveryFilters();
  }

  Future<void> _load() async {
    try {
      final saved = await _repo.filters();
      state = saved.copyWith(lookingFor: state.lookingFor);
    } on ApiException catch (e) {
      debugPrint('Could not load discovery preferences: $e');
    }
  }

  void update(DiscoveryFilters next) => state = next;
  void reset() => state = const DiscoveryFilters();

  /// Stores the filters as the account's discovery preferences.
  Future<void> save() => _repo.saveFilters(state);
}

final filtersProvider =
    NotifierProvider<FiltersController, DiscoveryFilters>(
  FiltersController.new,
);

/// On/off preferences used by Settings. Religion and nationality
/// visibility are saved to the profile; the others are device-only until
/// the API supports them.
class SettingsController extends Notifier<Map<String, bool>> {
  static const _profileKeys = {'showReligion', 'showNationality'};

  @override
  Map<String, bool> build() {
    // Follow the profile when it reloads, without resetting other toggles.
    ref.listen(
      sessionProvider.select(
        (s) => (s.value?.user?.showReligion, s.value?.user?.showNationality),
      ),
      (_, next) => state = {
        ...state,
        'showReligion': ?next.$1,
        'showNationality': ?next.$2,
      },
    );
    final user = ref.read(sessionProvider).value?.user;
    return {
      'showDistance': true,
      'showReligion': user?.showReligion ?? true,
      'showNationality': user?.showNationality ?? true,
      'pushMessages': true,
      'pushRequests': true,
      'pushPromos': false,
      'incognito': false,
    };
  }

  /// Flips [key]. Returns false, and puts the old value back, if saving it
  /// to the server failed.
  Future<bool> toggle(String key) async {
    final next = !(state[key] ?? false);
    state = {...state, key: next};
    if (!_profileKeys.contains(key)) return true;
    try {
      await ref.read(profileRepositoryProvider).updateProfile(
            showReligion: key == 'showReligion' ? next : null,
            showNationality: key == 'showNationality' ? next : null,
          );
      return true;
    } on ApiException {
      state = {...state, key: !next};
      return false;
    }
  }
}

final settingsProvider =
    NotifierProvider<SettingsController, Map<String, bool>>(
  SettingsController.new,
);
