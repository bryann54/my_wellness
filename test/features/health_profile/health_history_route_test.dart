import 'package:auto_route/auto_route.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_wellness/common/helpers/app_router.gr.dart';
import 'package:my_wellness/common/res/app_theme.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/appbar/custom_app_bar.dart';
import 'package:my_wellness/core/api_client/client/api_client.dart';
import 'package:my_wellness/core/api_client/endpoints/api_endpoints.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/core/errors/failures.dart';
import 'package:my_wellness/features/account/presentation/bloc/account_bloc.dart';
import 'package:my_wellness/features/health_profile/domain/entities/health_history.dart';
import 'package:my_wellness/features/health_profile/domain/repositories/health_history_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('native medical history opens, skips, and resumes DHA linking', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = _DhaApi();
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      dotenv.loadFromString(envString: 'BASE_URL=https://example.test');
      await configureDependencies();
      await getIt.unregister<ApiClient>();
      getIt.registerSingleton<ApiClient>(api);
      await getIt.unregister<HealthHistoryRepository>();
      getIt.registerSingleton<HealthHistoryRepository>(_History());
      await AppLocalizations.preloadSupportedLocales();
    });
    addTearDown(getIt.reset);
    final router = RootStackRouter.build(
      routes: [
        AutoRoute(page: MyHealthRoute.page, path: '/', initial: true),
        AutoRoute(page: ShrConsentRoute.page, path: '/link-records'),
      ],
    );
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => getIt<AccountBloc>(),
        child: MaterialApp.router(
          routerConfig: router.config(),
          theme: AppTheme.light,
          localizationsDelegates: const [AppLocalizations.delegate],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CustomAppBar), findsOneWidget);
    expect(find.text('MEDICAL HISTORY'), findsOneWidget);
    expect(find.byType(ActionChip), findsNothing);
    await tester.tap(find.text('Request DHA consent'));
    await tester.pumpAndSettle();
    expect(find.text('LINK YOUR HEALTH RECORDS'), findsOneWidget);
    expect(find.text('Link your health records'), findsNothing);

    await tester.ensureVisible(find.text('Skip for now'));
    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    expect(find.text('MEDICAL HISTORY'), findsOneWidget);
    expect(find.text('Continue linking'), findsOneWidget);
    await tester.tap(find.text('Continue linking'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '1234');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Confirm'));
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(find.text('Health records linked'), findsOneWidget);
    await tester.ensureVisible(find.text('Done'));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Refresh from DHA'), findsOneWidget);
    expect(api.posts, [
      ApiEndpoints.shrRequestConsent,
      ApiEndpoints.shrVisitVerify('fixture'),
    ]);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

class _History implements HealthHistoryRepository {
  @override
  Future<Either<Failure, HealthHistory>> load() async =>
      const Right(HealthHistory());
}

class _DhaApi extends Fake implements ApiClient {
  final posts = <String>[];
  bool requested = false;
  bool linked = false;

  @override
  Future<T> get<T>({
    required String url,
    Map<String, dynamic>? query,
    Options? options,
  }) async {
    expect(options?.headers?['requiresToken'], isTrue);
    return switch (url) {
      ApiEndpoints.shrResyncStatus =>
        <String, dynamic>{
              'has_open_visit': linked,
              'can_resync': !requested || linked,
              'consent_request_status': requested && !linked
                  ? 'requested'
                  : null,
            }
            as T,
      ApiEndpoints.shrVisitMine =>
        <String, dynamic>{
              'id': 'fixture',
              'status': linked ? 'open' : 'pending_otp',
            }
            as T,
      _ => throw StateError('Unexpected GET $url'),
    };
  }

  @override
  Future<T> post<T>({
    required String url,
    dynamic payload,
    Options? options,
  }) async {
    expect(options?.headers?['requiresToken'], isTrue);
    posts.add(url);
    if (url == ApiEndpoints.shrRequestConsent) {
      requested = true;
      return <String, dynamic>{'status': 'queued'} as T;
    }
    expect(url, ApiEndpoints.shrVisitVerify('fixture'));
    expect(payload, {'otp': '1234'});
    linked = true;
    return <String, dynamic>{'id': 'fixture', 'status': 'open'} as T;
  }
}
