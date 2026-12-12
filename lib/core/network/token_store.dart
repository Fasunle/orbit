import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where the signed-in session's access token lives.
///
/// The default keeps it in memory, so a cold start signs the person out.
/// Before release, swap [tokenStoreProvider] for a secure, persistent store
/// (for example one backed by `flutter_secure_storage`); nothing else needs
/// to change.
abstract interface class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}

class InMemoryTokenStore implements TokenStore {
  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}

final tokenStoreProvider = Provider<TokenStore>((ref) => InMemoryTokenStore());
