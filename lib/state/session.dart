import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_client.dart';
import '../core/network/token_store.dart';
import '../data/repositories/auth_repository.dart';
import '../models/models.dart';
import 'onboarding_state.dart';

enum SessionStatus {
  /// No token: Welcome and sign-in only.
  signedOut,

  /// Signed in but sign-up isn't finished: onboarding screens only.
  onboarding,

  /// Fully set up: the main app.
  active,
}

class Session {
  const Session(this.status, [this.user]);
  const Session.signedOut() : this(SessionStatus.signedOut);

  final SessionStatus status;
  final UserProfile? user;
}

/// Who is signed in. The router reads this to decide where people may go.
///
/// On start it restores the stored token and asks the API who it belongs
/// to. A 401 signs out quietly; any other failure surfaces as an error so
/// Splash can offer a retry instead of throwing people out when offline.
class SessionController extends AsyncNotifier<Session> {
  AuthRepository get _auth => ref.read(authRepositoryProvider);
  TokenStore get _tokens => ref.read(tokenStoreProvider);

  @override
  Future<Session> build() async {
    final token = await _tokens.read();
    if (token == null) return const Session.signedOut();
    try {
      return _fromUser(await _auth.me());
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _tokens.clear();
        return const Session.signedOut();
      }
      rethrow;
    }
  }

  Session _fromUser(UserProfile u) => Session(
        u.onboarded ? SessionStatus.active : SessionStatus.onboarding,
        u,
      );

  /// Call after any successful sign-in.
  Future<void> signedIn(AuthResult result) async {
    await _tokens.write(result.token);
    state = AsyncData(_fromUser(result.user));
  }

  Future<void> completeOnboarding() async {
    final user = await _auth.completeOnboarding(ref.read(onboardingProvider));
    state = AsyncData(_fromUser(user));
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on ApiException {
      // Signing out locally still matters if the server call fails.
    }
    await _tokens.clear();
    state = const AsyncData(Session.signedOut());
  }

  Future<void> deleteAccount({String? reason}) async {
    await _auth.deleteAccount(reason: reason);
    await _tokens.clear();
    state = const AsyncData(Session.signedOut());
  }

  /// Splash's "Try again".
  Future<void> retry() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }
}

final sessionProvider = AsyncNotifierProvider<SessionController, Session>(
  SessionController.new,
);
