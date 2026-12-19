import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:orbit/core/network/token_store.dart';
import 'package:orbit/data/repositories/auth_repository.dart';
import 'package:orbit/state/onboarding_state.dart';
import 'package:orbit/main.dart';
import 'package:orbit/models/models.dart';
import 'package:orbit/router/router.dart';
import 'package:orbit/router/routes.dart';
import 'package:orbit/state/session.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('sessionRedirect', () {
    const signedOut = Session.signedOut();
    const user = UserProfile(
      id: 'u',
      firstName: 'Ada',
      coinBalance: 0,
      onboarded: true,
    );
    const onboarding = Session(SessionStatus.onboarding, user);
    const active = Session(SessionStatus.active, user);

    test('splash is always allowed', () {
      expect(sessionRedirect(Routes.splash, null), isNull);
      expect(sessionRedirect(Routes.splash, active), isNull);
    });

    test('unknown session waits on splash', () {
      expect(sessionRedirect(Routes.discover, null), Routes.splash);
    });

    test('signed out people only see public screens', () {
      expect(sessionRedirect(Routes.welcome, signedOut), isNull);
      expect(sessionRedirect(Routes.phoneCode, signedOut), isNull);
      expect(sessionRedirect(Routes.discover, signedOut), Routes.welcome);
      expect(sessionRedirect(Routes.chats, signedOut), Routes.welcome);
    });

    test('mid sign-up stays in onboarding', () {
      expect(sessionRedirect(Routes.photos, onboarding), isNull);
      expect(sessionRedirect(Routes.discover, onboarding), Routes.basicInfo);
    });

    test('active accounts skip sign-in and sign-up', () {
      expect(sessionRedirect(Routes.welcome, active), Routes.discover);
      expect(sessionRedirect(Routes.basicInfo, active), Routes.discover);
      expect(sessionRedirect(Routes.verified, active), isNull);
      expect(sessionRedirect(Routes.chats, active), isNull);
    });
  });

  test('sign in, finish onboarding, sign out', () async {
    final c = ProviderContainer();
    addTearDown(c.dispose);

    expect((await c.read(sessionProvider.future)).status,
        SessionStatus.signedOut);

    final auth = c.read(authRepositoryProvider);
    await c
        .read(sessionProvider.notifier)
        .signedIn(await auth.verifyCode('+234', '123456'));
    expect(c.read(sessionProvider).value!.status, SessionStatus.onboarding);

    await c.read(sessionProvider.notifier).completeOnboarding();
    expect(c.read(sessionProvider).value!.status, SessionStatus.active);

    await c.read(sessionProvider.notifier).signOut();
    expect(c.read(sessionProvider).value!.status, SessionStatus.signedOut);
  });

  test('a new number signs up on the basics step', () async {
    final tokens = InMemoryTokenStore();
    final auth = _SignupAuth(tokens);
    final c = ProviderContainer(
      overrides: [
        tokenStoreProvider.overrideWithValue(tokens),
        authRepositoryProvider.overrideWithValue(auth),
      ],
    );
    addTearDown(c.dispose);
    await c.read(sessionProvider.future);

    final session = c.read(sessionProvider.notifier);
    await session.signedIn(await auth.verifyCode('0803', '123456'));
    var s = c.read(sessionProvider).value!;
    expect(s.status, SessionStatus.onboarding);
    expect(s.user, isNull);
    expect(s.pendingSignup!.signupToken, 'st');

    c.read(onboardingProvider.notifier).setBirthday(year: 1998);
    await session.saveBasics();
    s = c.read(sessionProvider).value!;
    expect(auth.signedUpWith, 'st');
    expect(auth.birthday!.year, 1998);
    expect(s.user, isNotNull);
    expect(s.pendingSignup, isNull);
    expect(s.status, SessionStatus.onboarding);
  });

  testWidgets('cold start goes Splash to Welcome when signed out',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final original = FlutterError.onError;
    FlutterError.onError = (d) {
      final t = d.exceptionAsString();
      if (t.contains('overflowed') || t.contains('oogle')) return;
      original?.call(d);
    };
    addTearDown(() => FlutterError.onError = original);

    final c = ProviderContainer();
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const OrbitApp()),
    );
    final router = c.read(routerProvider);
    expect(router.state.matchedLocation, Routes.splash);

    await tester.pump(const Duration(milliseconds: 1900));
    await tester.pump(const Duration(milliseconds: 100));
    expect(router.state.matchedLocation, Routes.welcome);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    c.dispose();
  });
}

/// Mock auth where the code belongs to a number with no account yet.
class _SignupAuth extends MockAuthRepository {
  _SignupAuth(super.tokens);

  String? signedUpWith;
  DateTime? birthday;

  @override
  Future<AuthResult> verifyCode(String phoneNumber, String code) async =>
      const AuthResult.signupRequired(
        PendingSignup(
          signupToken: 'st',
          termsVersion: 't1',
          privacyVersion: 'p1',
        ),
      );

  @override
  Future<UserProfile> signup(PendingSignup pending, DateTime birthday) {
    signedUpWith = pending.signupToken;
    this.birthday = birthday;
    return super.signup(pending, birthday);
  }
}
