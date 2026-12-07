import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_wellness/core/api_client/client/api_client.dart';
import 'package:my_wellness/core/api_client/endpoints/api_endpoints.dart';
import 'package:my_wellness/core/api_client/interceptors/auth_interceptor.dart';
import 'package:my_wellness/core/errors/exceptions.dart';
import 'package:my_wellness/features/account/data/datasources/account_remote_datasource.dart';
import 'package:my_wellness/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:my_wellness/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:my_wellness/features/auth/data/models/signup_request_model.dart';
import 'package:my_wellness/features/auth/data/models/user_model.dart';
import 'package:my_wellness/features/auth/domain/entities/signup_pending_entity.dart';

void main() {
  test(
    'concurrent expired reads share one refresh and each retry once',
    () async {
      final storage = _RotationStorage();
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final initialReads = Completer<void>();
      var expired = 0;
      var refreshes = 0;
      var retried = 0;
      server.listen((request) async {
        final authorization = request.headers.value(
          HttpHeaders.authorizationHeader,
        );
        request.response.headers.contentType = ContentType.json;
        if (request.uri.path == ApiEndpoints.authTokenRefresh) {
          refreshes++;
          await initialReads.future;
          request.response.write(
            '{"access":"new-access","refresh":"new-refresh"}',
          );
        } else if (authorization == 'Bearer new-access') {
          retried++;
          request.response.write('{}');
        } else {
          expired++;
          if (expired == 2) initialReads.complete();
          request.response.statusCode = 401;
          request.response.write('{}');
        }
        await request.response.close();
      });

      final client = ApiClient(
        'http://127.0.0.1:${server.port}',
        AuthInterceptor(storage),
      );
      await Future.wait([
        client.get<Map<String, dynamic>>(url: '/api/test-resource/first/'),
        client.get<Map<String, dynamic>>(url: '/api/test-resource/second/'),
      ]);
      expect((expired, refreshes, retried), (2, 1, 2));
      expect(storage.refresh, 'new-refresh');
    },
  );

  for (final scenario in ['read', 'write', 'invalid', 'transient', 'public']) {
    test('shared auth client handles a $scenario 401 safely', () async {
      final storage = _RotationStorage();
      final interceptor = AuthInterceptor(storage);
      final invalidated = <bool>[];
      final subscription = interceptor.sessionInvalidated.listen(
        (_) => invalidated.add(true),
      );
      addTearDown(subscription.cancel);
      final requests = <(String, String, String?)>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        final auth = request.headers.value(HttpHeaders.authorizationHeader);
        requests.add((request.method, request.uri.path, auth));
        final data = await utf8.decoder.bind(request).join();
        final refresh = request.uri.path == ApiEndpoints.authTokenRefresh;
        request.response.headers.contentType = ContentType.json;
        if (refresh) {
          expect(auth, isNull);
          expect(jsonDecode(data), {'refresh': 'old-refresh'});
          if (scenario == 'invalid' || scenario == 'transient') {
            request.response.statusCode = scenario == 'invalid' ? 400 : 429;
            request.response.write('{}');
          } else {
            request.response.write(
              '{"access":"new-access","refresh":"new-refresh"}',
            );
          }
        } else if (auth == 'Bearer new-access') {
          request.response.write('{"ok":true}');
        } else {
          request.response.statusCode = 401;
          request.response.write('{}');
        }
        await request.response.close();
      });
      final client = ApiClient('http://127.0.0.1:${server.port}', interceptor);
      const path = '/api/test-resource/';
      final call = switch (scenario) {
        'write' => client.post<Map<String, dynamic>>(
          url: path,
          options: ApiClient.protected,
        ),
        'public' => client.get<Map<String, dynamic>>(
          url: path,
          options: ApiClient.open,
        ),
        _ => client.get<Map<String, dynamic>>(
          url: path,
          options: ApiClient.protected,
        ),
      };
      if (scenario == 'read') {
        expect(await call, {'ok': true});
      } else {
        await expectLater(call, throwsA(isA<UnauthorizedException>()));
      }
      expect(requests, [
        (
          scenario == 'write' ? 'POST' : 'GET',
          path,
          scenario == 'public' ? null : 'Bearer old-access',
        ),
        if (scenario != 'public') ('POST', ApiEndpoints.authTokenRefresh, null),
        if (scenario == 'read') ('GET', path, 'Bearer new-access'),
      ]);
      expect(storage.refresh, switch (scenario) {
        'invalid' => null,
        'read' || 'write' => 'new-refresh',
        _ => 'old-refresh',
      });
      expect(invalidated, scenario == 'invalid' ? [true] : isEmpty);
    });
  }

  test(
    'auth interceptor attaches a bearer token only on protected requests',
    () async {
      for (final protected in [true, false]) {
        final fixture = await _ServerFixture.start(
          response: const {},
          accessToken: 'fixture-token',
        );
        addTearDown(fixture.close);
        await fixture.client.get<Map<String, dynamic>>(
          url: protected ? ApiEndpoints.shrVisitMine : '/api/auth/countries/',
          options: protected ? ApiClient.protected : ApiClient.open,
        );
        final request = await fixture.request;
        expect(
          request.authorization,
          protected ? 'Bearer fixture-token' : isNull,
        );
      }
    },
  );

  group('account API contract', () {
    test('validation metadata stays separate from displayable text', () async {
      final fixture = await _ServerFixture.start(
        statusCode: 400,
        response: const {
          'error': {
            'detail': {'code': 'identity_not_found', 'phone': '254700000000'},
          },
        },
      );
      addTearDown(fixture.close);
      await expectLater(
        fixture.client.get<dynamic>(url: '/api/test-resource/'),
        throwsA(
          isA<ValidationException>()
              .having((error) => error.code, 'code', 'identity_not_found')
              .having(
                (error) => error.responseMessage,
                'displayable text',
                isNull,
              ),
        ),
      );
    });

    test('requests raw only for account settings', () async {
      for (final raw in [false, true]) {
        final fixture = await _ServerFixture.start(response: const {});
        addTearDown(fixture.close);
        await AccountRemoteDataSourceImpl(fixture.client).getProfile(raw: raw);
        final request = await fixture.request;
        expect(request.path, '/api/health-profile/');
        expect(request.query, raw ? {'raw': '1'} : <String, String>{});
      }
    });

    test(
      'sends both passwords and surfaces current-password validation',
      () async {
        final fixture = await _ServerFixture.start(
          statusCode: 400,
          response: const {
            'error': {
              'detail': {
                'current_password': ['Your current password is not correct.'],
              },
            },
          },
        );
        addTearDown(fixture.close);
        await expectLater(
          AccountRemoteDataSourceImpl(
            fixture.client,
          ).changePassword('old-password', 'new-password'),
          throwsA(
            isA<ValidationException>().having(
              (error) => error.responseMessage,
              'API message',
              'Your current password is not correct.',
            ),
          ),
        );
        final request = await fixture.request;
        expect(request.path, '/api/auth/change-password/');
        expect(request.json, {
          'current_password': 'old-password',
          'new_password': 'new-password',
        });
      },
    );
  });
  group('auth API contract', () {
    test('preserves structured confirmation errors for OTP routing', () async {
      final fixture = await _ServerFixture.start(
        statusCode: 400,
        response: const {
          'error': {
            'code': 'email_not_confirmed',
            'detail': {
              'message': 'Confirm your email address.',
              'email': 'member@example.com',
            },
          },
        },
      );
      addTearDown(fixture.close);

      try {
        await fixture.client.post<Map<String, dynamic>>(
          url: '/api/auth/login',
          payload: const {
            'identifier': 'member@example.com',
            'password': 'legacy-password',
          },
          options: ApiClient.open,
        );
        fail('Expected a ValidationException');
      } on ValidationException catch (error) {
        expect(error.code, 'email_not_confirmed');
        expect(error.message, 'Confirm your email address.');
        expect(error.details?['email'], 'member@example.com');
      }
    });

    test('signup sends the exact mobile contract payload', () async {
      final fixture = await _ServerFixture.start(
        response: const {
          'next_step': 'otp',
          'channel': 'email',
          'destination': 'member@example.com',
        },
      );
      addTearDown(fixture.close);
      final remote = AuthRemoteDataSourceImpl(fixture.client);

      await remote.signup(
        const SignupRequestModel(
          email: 'member@example.com',
          password: '123456',
          nationalIdNumber: '12345678',
          county: 'Nairobi',
          subCountyId: 1,
          constituencyId: 2,
          wardId: 3,
          identityVerificationId: 'verification-id',
          acceptedTerms: true,
          countryOfResidence: 'KE',
        ),
      );
      final request = await fixture.request;

      expect(request.path, '/api/auth/signup/');
      expect(request.json['password'], '123456');
      expect(request.json['accepted_terms'], isTrue);
      expect(request.json['identity_verification_id'], 'verification-id');
      expect(request.json['ward'], 3);
      expect(request.json['country_of_residence'], 'KE');
      expect(request.json, isNot(contains('subdomain')));
    });

    test(
      'password reset request forwards the optional delivery channel',
      () async {
        final fixture = await _ServerFixture.start(response: const {});
        addTearDown(fixture.close);
        final remote = AuthRemoteDataSourceImpl(fixture.client);

        await remote.requestPasswordReset(
          identifier: '254700000000',
          channel: 'sms',
        );
        final request = await fixture.request;

        expect(request.path, '/api/auth/password-reset/request/');
        expect(request.json, {'identifier': '254700000000', 'channel': 'sms'});
      },
    );

    test(
      'password reset confirmation sends code and six-digit passcode',
      () async {
        final fixture = await _ServerFixture.start(response: const {});
        addTearDown(fixture.close);
        final remote = AuthRemoteDataSourceImpl(fixture.client);

        await remote.confirmPasswordReset(
          identifier: 'member@example.com',
          code: '654321',
          newPassword: '123456',
        );
        final request = await fixture.request;

        expect(request.path, '/api/auth/password-reset/confirm/');
        expect(request.json, {
          'identifier': 'member@example.com',
          'code': '654321',
          'new_password': '123456',
        });
      },
    );
  });
}

class _CapturedRequest {
  const _CapturedRequest({
    required this.path,
    required this.json,
    required this.query,
    this.authorization,
  });

  final String path;
  final Map<String, dynamic> json;
  final Map<String, String> query;
  final String? authorization;
}

class _ServerFixture {
  _ServerFixture._({
    required this.server,
    required this.client,
    required this.request,
  });

  final HttpServer server;
  final ApiClient client;
  final Future<_CapturedRequest> request;

  static Future<_ServerFixture> start({
    required Map<String, dynamic> response,
    int statusCode = 200,
    String? accessToken,
  }) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final requestCompleter = Completer<_CapturedRequest>();
    server.listen((request) async {
      final raw = await utf8.decoder.bind(request).join();
      final body = raw.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(raw) as Map<String, dynamic>;
      if (!requestCompleter.isCompleted) {
        requestCompleter.complete(
          _CapturedRequest(
            path: request.uri.path,
            json: body,
            query: request.uri.queryParameters,
            authorization: request.headers.value(
              HttpHeaders.authorizationHeader,
            ),
          ),
        );
      }
      request.response.statusCode = statusCode;
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(response));
      await request.response.close();
    });

    final baseUrl = 'http://${server.address.host}:${server.port}';
    final local = _FakeAuthLocalDataSource(accessToken: accessToken);
    final client = ApiClient(baseUrl, AuthInterceptor(local));
    return _ServerFixture._(
      server: server,
      client: client,
      request: requestCompleter.future,
    );
  }

  Future<void> close() => server.close(force: true);
}

class _FakeAuthLocalDataSource implements AuthLocalDataSource {
  _FakeAuthLocalDataSource({this.accessToken});

  final String? accessToken;
  @override
  bool get isLoggedIn => false;

  @override
  Future<void> clearAuthData() async {}

  @override
  Future<void> clearPendingSignup() async {}

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<SignupPendingEntity?> getPendingSignup() async => null;

  @override
  Future<String?> getRefreshToken() async => null;

  @override
  Future<UserModel?> getUser() async => null;

  @override
  Future<void> savePendingSignup(SignupPendingEntity pending) async {}

  @override
  Future<void> saveTokens({
    required String access,
    required String refresh,
  }) async {}

  @override
  Future<void> saveUser(UserModel user) async {}
}

class _RotationStorage extends _FakeAuthLocalDataSource {
  String? access = 'old-access';
  String? refresh = 'old-refresh';

  @override
  Future<String?> getAccessToken() async => access;

  @override
  Future<String?> getRefreshToken() async => refresh;

  @override
  Future<void> saveTokens({
    required String access,
    required String refresh,
  }) async {
    this.access = access;
    this.refresh = refresh;
  }

  @override
  Future<void> clearAuthData() async {
    access = null;
    refresh = null;
  }
}
