import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/chat_repository.dart';
import '../data/repositories/connections_repository.dart';
import '../data/repositories/discovery_repository.dart';
import '../models/models.dart';
import 'app_state.dart';

/// Screen-facing data. Screens watch these and render loading, error and
/// data states; they never call repositories for reads directly.

/// Discover deck for the current filters. Passing or saving removes the
/// top card at once and tells the server in the background.
class DeckController extends AsyncNotifier<List<Person>> {
  DiscoveryRepository get _repo => ref.read(discoveryRepositoryProvider);

  @override
  Future<List<Person>> build() =>
      ref.watch(discoveryRepositoryProvider).deck(ref.watch(filtersProvider));

  void _drop(String id) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData([
      for (final p in current)
        if (p.id != id) p,
    ]);
  }

  Future<void> pass(String id) {
    _drop(id);
    return _repo.pass(id);
  }

  Future<void> saveForLater(String id) {
    _drop(id);
    return _repo.saveForLater(id);
  }

  /// Removes someone after a connect request was sent.
  void connected(String id) => _drop(id);

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }
}

final deckProvider = AsyncNotifierProvider<DeckController, List<Person>>(
  DeckController.new,
);

final nearbyProvider = FutureProvider<List<PersonSummary>>(
  (ref) => ref.watch(discoveryRepositoryProvider).nearby(),
);

final personProvider = FutureProvider.family<Person, String>(
  (ref, id) => ref.watch(discoveryRepositoryProvider).person(id),
);

class ConnectionsController extends AsyncNotifier<ConnectionsOverview> {
  ConnectionsRepository get _repo => ref.read(connectionsRepositoryProvider);

  @override
  Future<ConnectionsOverview> build() =>
      ref.watch(connectionsRepositoryProvider).overview();

  Future<void> accept(String id) async {
    await _repo.accept(id);
    state = AsyncData(await _repo.overview());
  }

  Future<void> decline(String id) async {
    await _repo.decline(id);
    state = AsyncData(await _repo.overview());
  }
}

final connectionsProvider =
    AsyncNotifierProvider<ConnectionsController, ConnectionsOverview>(
  ConnectionsController.new,
);

final chatsProvider = FutureProvider<List<ChatPreview>>(
  (ref) => ref.watch(chatRepositoryProvider).chats(),
);

/// One conversation. [send] appends at once so typing feels instant.
class ThreadController extends AsyncNotifier<List<ChatMessage>> {
  ThreadController(this.personId);
  final String personId;

  @override
  Future<List<ChatMessage>> build() =>
      ref.watch(chatRepositoryProvider).messages(personId);

  Future<void> send(String text) async {
    final sent = await ref.read(chatRepositoryProvider).send(personId, text);
    state = AsyncData([...?state.value, sent]);
    ref.invalidate(chatsProvider);
  }
}

final threadProvider = AsyncNotifierProvider.family<ThreadController,
    List<ChatMessage>, String>(ThreadController.new);

final icebreakersProvider = FutureProvider.family<List<String>, String>(
  (ref, personId) => ref.watch(chatRepositoryProvider).icebreakers(personId),
);
