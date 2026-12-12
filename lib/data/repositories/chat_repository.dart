import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../models/models.dart';
import '../mock_data.dart';

/// Chat list, threads and sending. Real-time delivery (websocket or push)
/// can be layered on later by invalidating [chatsProvider] / thread
/// providers when an event arrives.
abstract interface class ChatRepository {
  Future<List<ChatPreview>> chats();
  Future<List<ChatMessage>> messages(String personId);

  /// Sends a message. The server charges the message price.
  Future<ChatMessage> send(String personId, String text);

  Future<List<String>> icebreakers(String personId);
}

class ApiChatRepository implements ChatRepository {
  const ApiChatRepository(this._api);
  final ApiClient _api;

  @override
  Future<List<ChatPreview>> chats() async =>
      jsonList(await _api.get('/chats'), ChatPreview.fromJson);

  @override
  Future<List<ChatMessage>> messages(String personId) async => jsonList(
        await _api.get('/chats/$personId/messages'),
        ChatMessage.fromJson,
      );

  @override
  Future<ChatMessage> send(String personId, String text) async =>
      ChatMessage.fromJson(
        await _api.post('/chats/$personId/messages', body: {'text': text}),
      );

  @override
  Future<List<String>> icebreakers(String personId) async {
    final body = await _api.get('/chats/$personId/icebreakers');
    return (body as List).cast<String>();
  }
}

class MockChatRepository implements ChatRepository {
  static const _latency = Duration(milliseconds: 300);
  final _threads = <String, List<ChatMessage>>{};

  @override
  Future<List<ChatPreview>> chats() =>
      Future.delayed(_latency, () => MockData.chats(DateTime.now()));

  @override
  Future<List<ChatMessage>> messages(String personId) => Future.delayed(
        _latency,
        () => List.of(
          _threads.putIfAbsent(
            personId,
            () => personId == 'adaeze' ? MockData.thread(DateTime.now()) : [],
          ),
        ),
      );

  @override
  Future<ChatMessage> send(String personId, String text) =>
      Future.delayed(const Duration(milliseconds: 120), () {
        final m = ChatMessage(
          id: 'local-${DateTime.now().microsecondsSinceEpoch}',
          mine: true,
          text: text,
          sentAt: DateTime.now(),
        );
        _threads.putIfAbsent(personId, () => []).add(m);
        return m;
      });

  @override
  Future<List<String>> icebreakers(String personId) =>
      Future.value(MockData.icebreakers);
}

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  return config.useMockBackend
      ? MockChatRepository()
      : ApiChatRepository(ref.watch(apiClientProvider));
});
