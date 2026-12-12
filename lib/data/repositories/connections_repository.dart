import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../models/models.dart';
import '../mock_data.dart';

class ConnectionsOverview {
  const ConnectionsOverview({
    required this.requests,
    required this.sent,
    required this.connected,
  });

  final List<PersonSummary> requests;
  final List<PersonSummary> sent;
  final List<PersonSummary> connected;

  factory ConnectionsOverview.fromJson(Map<String, dynamic> j) =>
      ConnectionsOverview(
        requests: jsonList(j['requests'], PersonSummary.fromJson),
        sent: jsonList(j['sent'], PersonSummary.fromJson),
        connected: jsonList(j['connected'], PersonSummary.fromJson),
      );
}

/// Connection requests in and out, and accepted connections.
abstract interface class ConnectionsRepository {
  Future<ConnectionsOverview> overview();

  /// Sends a request. The server charges the connect price and returns the
  /// new coin balance.
  Future<int> requestConnect(String personId);

  Future<void> accept(String personId);
  Future<void> decline(String personId);
}

class ApiConnectionsRepository implements ConnectionsRepository {
  const ApiConnectionsRepository(this._api);
  final ApiClient _api;

  @override
  Future<ConnectionsOverview> overview() async =>
      ConnectionsOverview.fromJson(await _api.get('/connections'));

  @override
  Future<int> requestConnect(String personId) async {
    final body = await _api.post('/connections', body: {'personId': personId});
    return (body as Map<String, dynamic>)['coinBalance'] as int;
  }

  @override
  Future<void> accept(String personId) =>
      _api.post('/connections/$personId/accept');

  @override
  Future<void> decline(String personId) =>
      _api.post('/connections/$personId/decline');
}

class MockConnectionsRepository implements ConnectionsRepository {
  static const _latency = Duration(milliseconds: 350);

  final _requests = [...MockData.requests];
  final _sent = [...MockData.sent];
  final _connected = [...MockData.connected];

  @override
  Future<ConnectionsOverview> overview() => Future.delayed(
        _latency,
        () => ConnectionsOverview(
          requests: List.unmodifiable(_requests),
          sent: List.unmodifiable(_sent),
          connected: List.unmodifiable(_connected),
        ),
      );

  /// The mock leaves charging to the local coin balance, so it returns -1.
  @override
  Future<int> requestConnect(String personId) =>
      Future.delayed(_latency, () => -1);

  @override
  Future<void> accept(String personId) => Future.delayed(_latency, () {
        final i = _requests.indexWhere((r) => r.id == personId);
        if (i < 0) return;
        final r = _requests.removeAt(i);
        _connected.insert(
          0,
          PersonSummary(id: r.id, name: r.name, palette: r.palette),
        );
      });

  @override
  Future<void> decline(String personId) => Future.delayed(
        _latency,
        () => _requests.removeWhere((r) => r.id == personId),
      );
}

final connectionsRepositoryProvider = Provider<ConnectionsRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  return config.useMockBackend
      ? MockConnectionsRepository()
      : ApiConnectionsRepository(ref.watch(apiClientProvider));
});
