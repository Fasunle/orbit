import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:orbit/core/config/app_config.dart';
import 'package:orbit/core/device/device_identity.dart';
import 'package:orbit/core/network/api_client.dart';
import 'package:orbit/core/network/token_store.dart';
import 'package:orbit/data/profile_mapping.dart';
import 'package:orbit/data/repositories/auth_repository.dart';
import 'package:orbit/models/models.dart';
import 'package:orbit/state/auth_flow.dart';

const _config = AppConfig(
  apiBaseUrl: 'https://api.test/v1',
  environment: 'test',
);

http.Response _json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

Map<String, dynamic> _profile({int interests = 3}) => {
      'userId': 'u1',
      'status': 'pending',
      'verified': false,
      'firstName': 'Ada',
      'dateOfBirth': '1998-05-21',
      'age': 28,
      'timeZone': 'Africa/Lagos',
      'sex': 'female',
      'seeking': ['male'],
      'intent': 'both',
      'bio': null,
      'city': null,
      'religion': null,
      'nationality': 'NG',
      'showReligion': false,
      'showNationality': true,
      'interests': [
        for (var i = 0; i < interests; i++)
          {'id': i, 'slug': 's$i', 'name': 'I$i', 'category': 'c', 'emoji': null},
      ],
      'completeness': 60,
    };

List<Map<String, dynamic>> _photos(int n, {String status = 'approved'}) => [
      for (var i = 0; i < n; i++)
        {
          'id': 'p$i',
          'status': status,
          'position': i,
          'urls': {'display': 'https://img/$i', 'thumb': 'https://img/t$i'},
        },
    ];

void main() {
  group('ApiClient', () {
    test('sends the bearer token and the device time zone', () async {
      late http.BaseRequest seen;
      final tokens = InMemoryTokenStore();
      await tokens.write(
        const AuthTokens(accessToken: 'a1', refreshToken: 'r1'),
      );
      final api = ApiClient(
        config: _config,
        tokens: tokens,
        device: const FakeDeviceIdentity(zone: 'Europe/London'),
        httpClient: MockClient((r) async {
          seen = r;
          return _json({'ok': true});
        }),
      );

      await api.get('/me/profile');
      expect(seen.url.toString(), 'https://api.test/v1/me/profile');
      expect(seen.headers['Authorization'], 'Bearer a1');
      expect(seen.headers['X-Time-Zone'], 'Europe/London');
    });

    test('rotates an expired access token once and retries', () async {
      final tokens = InMemoryTokenStore();
      await tokens.write(
        const AuthTokens(accessToken: 'old', refreshToken: 'r1'),
      );
      final calls = <String>[];
      final api = ApiClient(
        config: _config,
        tokens: tokens,
        device: const FakeDeviceIdentity(),
        httpClient: MockClient((r) async {
          calls.add('${r.url.path} ${r.headers['Authorization']}');
          if (r.url.path.endsWith('/auth/refresh')) {
            expect(jsonDecode(r.body), {'refreshToken': 'r1'});
            return _json({'accessToken': 'new', 'refreshToken': 'r2'});
          }
          return r.headers['Authorization'] == 'Bearer new'
              ? _json({'ok': true})
              : _json({'error': {'code': 'UNAUTHENTICATED'}}, 401);
        }),
      );

      expect(await api.get('/me/profile'), {'ok': true});
      expect(calls, [
        '/v1/me/profile Bearer old',
        '/v1/auth/refresh null',
        '/v1/me/profile Bearer new',
      ]);
      expect((await tokens.read())!.refreshToken, 'r2');
    });

    test('clears tokens and reports expiry when refresh is refused', () async {
      final tokens = InMemoryTokenStore();
      await tokens.write(
        const AuthTokens(accessToken: 'old', refreshToken: 'used'),
      );
      final api = ApiClient(
        config: _config,
        tokens: tokens,
        device: const FakeDeviceIdentity(),
        httpClient: MockClient(
          (r) async => _json(
            {'error': {'code': 'REFRESH_TOKEN_REUSED', 'message': 'Signed out'}},
            401,
          ),
        ),
      );
      var expired = false;
      api.sessionExpired.listen((_) => expired = true);

      await expectLater(
        api.get('/me/profile'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
      );
      await Future<void>.delayed(Duration.zero);
      expect(expired, isTrue);
      expect(await tokens.read(), isNull);
    });

    test('maps the error body to ApiException', () async {
      final api = ApiClient(
        config: _config,
        tokens: InMemoryTokenStore(),
        device: const FakeDeviceIdentity(),
        httpClient: MockClient(
          (r) async => _json({
            'error': {
              'code': 'UNDERAGE',
              'message': 'You must be 18 or older to use ORBIT',
              'details': null,
            },
          }, 422),
        ),
      );
      await expectLater(
        api.post('/auth/signup', auth: false),
        throwsA(
          isA<ApiException>()
              .having((e) => e.code, 'code', 'UNDERAGE')
              .having((e) => e.message, 'message', contains('18')),
        ),
      );
    });
  });

  group('ApiAuthRepository', () {
    test('new phone numbers need sign-up; no tokens are stored', () async {
      final tokens = InMemoryTokenStore();
      final api = ApiClient(
        config: _config,
        tokens: tokens,
        device: const FakeDeviceIdentity(id: 'device-123'),
        httpClient: MockClient((r) async {
          expect(jsonDecode(r.body), {
            'phone': '08031234567',
            'code': '123456',
            'deviceId': 'device-123',
          });
          return _json({
            'status': 'signup_required',
            'signupToken': 'st',
            'termsVersion': 't1',
            'privacyVersion': 'p1',
          });
        }),
      );
      final repo = ApiAuthRepository(
        api,
        tokens,
        const FakeDeviceIdentity(id: 'device-123'),
      );

      final result = await repo.verifyCode('08031234567', '123456');
      expect(result.needsSignup, isTrue);
      expect(result.signup!.signupToken, 'st');
      expect(await tokens.read(), isNull);
    });

    test('sign-up stores the session and loads the profile', () async {
      final tokens = InMemoryTokenStore();
      final api = ApiClient(
        config: _config,
        tokens: tokens,
        device: const FakeDeviceIdentity(),
        httpClient: MockClient((r) async {
          switch (r.url.path) {
            case '/v1/auth/signup':
              expect(jsonDecode(r.body)['dateOfBirth'], '1998-05-07');
              return _json({
                'status': 'signed_in',
                'session': {
                  'accessToken': 'a',
                  'accessTokenExpiresIn': 900,
                  'refreshToken': 'r',
                  'refreshTokenExpiresAt': '2027-01-01T00:00:00.000Z',
                },
                'user': {'id': 'u1', 'status': 'pending', 'hasPhone': true},
              }, 201);
            case '/v1/me/profile':
              return _json(_profile());
            case '/v1/me/photos':
              return _json(_photos(3));
          }
          return _json({}, 404);
        }),
      );
      final repo =
          ApiAuthRepository(api, tokens, const FakeDeviceIdentity());

      final user = await repo.signup(
        const PendingSignup(
          signupToken: 'st',
          termsVersion: 't1',
          privacyVersion: 'p1',
        ),
        DateTime(1998, 5, 7),
      );
      expect(user.id, 'u1');
      expect(user.onboarded, isTrue);
      expect(user.timeZone, 'Africa/Lagos');
      expect((await tokens.read())!.accessToken, 'a');
    });
  });

  group('UserProfile.fromProfileJson', () {
    test('is onboarded only with 3+ interests and 3+ usable photos', () {
      expect(
        UserProfile.fromProfileJson(_profile(), usablePhotoCount: 3).onboarded,
        isTrue,
      );
      expect(
        UserProfile.fromProfileJson(_profile(), usablePhotoCount: 2).onboarded,
        isFalse,
      );
      expect(
        UserProfile.fromProfileJson(_profile(interests: 2), usablePhotoCount: 3)
            .onboarded,
        isFalse,
      );
    });

    test('rejected photos do not count', () {
      final photos = [
        for (final j in [..._photos(2), ..._photos(1, status: 'rejected')])
          ProfilePhoto.fromJson(j),
      ];
      expect(photos.where((p) => p.usable).length, 2);
      expect(photos.last.status, PhotoStatus.rejected);
    });
  });

  group('ProfileMapping', () {
    test('maps the sign-up chips to the API vocabulary', () {
      expect(ProfileMapping.sexFor('Woman'), 'female');
      expect(ProfileMapping.sexFor('Another option'), isNull);
      expect(ProfileMapping.sexesFor('Everyone'), ['male', 'female']);
      expect(ProfileMapping.showMeFor(['male']), 'Men');
      expect(ProfileMapping.showMeFor(['female', 'male']), 'Everyone');
      expect(ProfileMapping.intentFor({'Dating', 'Networking'}), 'both');
      expect(ProfileMapping.intentFor({'Dating'}), 'dating');
      expect(ProfileMapping.intentFor({'Networking'}), 'friendship');
      expect(ProfileMapping.intentFor({}), isNull);
    });
  });

  test('localDateString pads calendar dates', () {
    expect(localDateString(DateTime(2001, 2, 3)), '2001-02-03');
  });

  test('maskPhone hides the middle digits', () {
    expect(maskPhone('+2348031234417'), '+234 803 ••• 4417');
    expect(maskPhone('0803 123 4417'), '0803 ••• 4417');
  });

  test('newDeviceId is a UUID v4', () {
    expect(
      newDeviceId(),
      matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')),
    );
  });
}
