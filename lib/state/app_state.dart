import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock_data.dart';

/// Coin balance shared by every screen that shows the gold chip.
class CoinController extends Notifier<int> {
  @override
  int build() => MockData.coinBalance;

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

/// Position in the Discover deck. Past the end means "no one left".
class DeckController extends Notifier<int> {
  @override
  int build() => 0;

  void next() => state++;
  void reset() => state = 0;
}

final deckProvider = NotifierProvider<DeckController, int>(
  DeckController.new,
);

/// Discovery filters (Filters.dc.html).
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

class FiltersController extends Notifier<DiscoveryFilters> {
  @override
  DiscoveryFilters build() => const DiscoveryFilters();

  void update(DiscoveryFilters next) => state = next;
  void reset() => state = const DiscoveryFilters();
}

final filtersProvider =
    NotifierProvider<FiltersController, DiscoveryFilters>(
  FiltersController.new,
);

/// Simple on/off preferences used by Settings.
class SettingsController extends Notifier<Map<String, bool>> {
  @override
  Map<String, bool> build() => {
        'showDistance': true,
        'showReligion': true,
        'showNationality': true,
        'pushMessages': true,
        'pushRequests': true,
        'pushPromos': false,
        'incognito': false,
      };

  void toggle(String key) => state = {...state, key: !(state[key] ?? false)};
}

final settingsProvider =
    NotifierProvider<SettingsController, Map<String, bool>>(
  SettingsController.new,
);
