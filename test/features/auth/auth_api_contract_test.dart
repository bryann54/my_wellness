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
              (error) => error.message,
              'message',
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
    final client = ApiClient(baseUrl, AuthInterceptor(local, baseUrl));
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
