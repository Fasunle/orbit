import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/network/token_store.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../models/models.dart';
import 'onboarding_state.dart';

enum SessionStatus {
  /// No token: Welcome and sign-in only.
  signedOut,

  /// Signed in (or verified, waiting to create the account) but sign-up
  /// isn't finished: onboarding screens only.
  onboarding,

  /// Fully set up: the main app.
  active,
}

class Session {
  const Session(this.status, [this.user, this.pendingSignup]);
  const Session.signedOut() : this(SessionStatus.signedOut);

  final SessionStatus status;

  /// Null while [pendingSignup] is set: the account doesn't exist yet.
  final UserProfile? user;

  /// A verified phone with no account yet. The account is created on the
  /// basics step, once the birthday is known.
  final PendingSignup? pendingSignup;
}

/// Who is signed in. The router reads this to decide where people may go.
///
/// On start it restores the stored tokens and asks the API who they belong
/// to. A 401 signs out quietly; any other failure surfaces as an error so
/// Splash can offer a retry instead of throwing people out when offline.
class SessionController extends AsyncNotifier<Session> {
  AuthRepository get _auth => ref.read(authRepositoryProvider);
  ProfileRepository get _profile => ref.read(profileRepositoryProvider);
  TokenStore get _tokens => ref.read(tokenStoreProvider);

  StreamSubscription<void>? _expiry;

  @override
  Future<Session> build() async {
    if (!ref.read(appConfigProvider).useMockBackend && _expiry == null) {
      // The refresh token was rejected: the session is over everywhere.
      _expiry = ref.read(apiClientProvider).sessionExpired.listen(
            (_) => _setSignedOut(),
          );
      ref.onDispose(() {
        _expiry?.cancel();
        _expiry = null;
      });
    }

    if (await _tokens.read() == null) return const Session.signedOut();
    try {
      final user = await _auth.me();
      if (!user.onboarded) _prefillDraft(user);
      return _fromUser(user);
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

  void _prefillDraft(UserProfile user) =>
      ref.read(onboardingProvider.notifier).prefillFrom(user);

  /// Ends the session locally; the next sign-in starts a fresh draft.
  void _setSignedOut() {
    ref.invalidate(onboardingProvider);
    state = const AsyncData(Session.signedOut());
  }

  /// Call after any successful sign-in or code check.
  Future<void> signedIn(AuthResult result) async {
    final user = result.user;
    if (user != null && !user.onboarded) _prefillDraft(user);
    state = AsyncData(
      user != null
          ? _fromUser(user)
          : Session(SessionStatus.onboarding, null, result.signup),
    );
  }

  /// Saves the basics step. For a new phone number this first creates the
  /// account (the API checks the person is 18+).
  Future<void> saveBasics() async {
    final draft = ref.read(onboardingProvider);
    final pending = state.value?.pendingSignup;
    if (pending != null) {
      final user = await _auth.signup(pending, draft.birthday);
      state = AsyncData(Session(SessionStatus.onboarding, user));
    }
    await _profile.saveBasics(draft);
    await reloadUser(keepOnboarding: true);
  }

  /// Re-reads the profile, e.g. after an edit. While sign-up is running the
  /// status stays [SessionStatus.onboarding] so the flow isn't cut short.
  Future<void> reloadUser({bool keepOnboarding = false}) async {
    final user = await _auth.me();
    final current = state.value?.status;
    state = AsyncData(
      keepOnboarding && current == SessionStatus.onboarding
          ? Session(SessionStatus.onboarding, user)
          : _fromUser(user),
    );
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
    _setSignedOut();
  }

  Future<void> deleteAccount({String? reason}) async {
    await _auth.deleteAccount(reason: reason);
    await _tokens.clear();
    _setSignedOut();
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
