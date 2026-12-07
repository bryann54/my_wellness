import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_wellness/common/helpers/app_router.gr.dart';
import 'package:my_wellness/common/helpers/base_usecase.dart';
import 'package:my_wellness/common/notifiers/locale_provider.dart';
import 'package:my_wellness/common/res/app_theme.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/app_tab_bar.dart';
import 'package:my_wellness/common/widgets/appbar/custom_app_bar.dart';
import 'package:my_wellness/core/api_client/client/api_client.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/core/errors/failures.dart';
import 'package:my_wellness/features/account/domain/entities/health_profile.dart';
import 'package:my_wellness/features/account/domain/repositories/account_repository.dart';
import 'package:my_wellness/features/account/presentation/bloc/account_bloc.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/editable_details_section.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/profile_details_shimmer.dart';
import 'package:my_wellness/features/geography/data/datasources/geography_remote_datasource.dart';
import 'package:my_wellness/features/geography/domain/entities/county.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _profile = HealthProfile(
  email: 'test@example.test',
  fullName: 'Test Member',
  phone: '',
  memberCode: '',
  gender: 'female',
  occupation: 'Teacher',
);

void main() {
  for (final route in <PageRouteInfo>[
    const SettingsRoute(),
    ProfileDetailsRoute(profile: _profile),
  ]) {
    testWidgets(
      '${route.routeName} uses separate screens and shares the profile cache',
      (tester) async {
        final isProfileRoute = route is ProfileDetailsRoute;
        tester.view.physicalSize = Size(isProfileRoute ? 320 : 390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repository = _AccountRepository();
        final api = _ApiClient();
        await tester.runAsync(() async {
          SharedPreferences.setMockInitialValues({});
          dotenv.loadFromString(envString: 'BASE_URL=https://example.test');
          await configureDependencies();
          await getIt.unregister<AccountRepository>();
          getIt.registerSingleton<AccountRepository>(repository);
          await getIt.unregister<ApiClient>();
          getIt.registerSingleton<ApiClient>(api);
          await getIt.unregister<GeographyRemoteDataSource>();
          getIt.registerSingleton<GeographyRemoteDataSource>(_Geography());
          await AppLocalizations.preloadSupportedLocales();
        });
        addTearDown(getIt.reset);

        final router = RootStackRouter.build(
          routes: [
            AutoRoute(
              page: SettingsRoute.page,
              path: '/account',
              initial: true,
            ),
            AutoRoute(page: ProfileDetailsRoute.page, path: '/profile-details'),
          ],
        );
        final account = getIt<AccountBloc>();
        addTearDown(account.close);
        final routerConfig = router.config(
          deepLinkBuilder: (_) => DeepLink([route]),
        );
        final locale = LocaleProvider();
        addTearDown(locale.dispose);
        await tester.pumpWidget(
          BlocProvider.value(
            value: account,
            child: ChangeNotifierProvider.value(
              value: locale,
              child: Consumer<LocaleProvider>(
                builder: (context, provider, _) => MaterialApp.router(
                  routerConfig: routerConfig,
                  locale: provider.locale,
                  supportedLocales: const [Locale('en'), Locale('sw')],
                  localizationsDelegates: const [
                    AppLocalizations.delegate,
                    ...GlobalMaterialLocalizations.delegates,
                  ],
                  theme: isProfileRoute ? AppTheme.dark : AppTheme.light,
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(disableAnimations: true),
                    child: child!,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (!isProfileRoute) {
          expect(find.text('ACCOUNT SETTINGS'), findsOneWidget);
          expect(find.byType(EditableDetailsSection), findsNothing);
          expect(repository.rawRequests, 0);
          await tester.tap(find.text('Language'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Kiswahili'));
          await tester.pumpAndSettle();
          expect(find.text('MIPANGILIO YA AKAUNTI'), findsOneWidget);
          expect(
            LocaleProvider()..loadLocale(),
            isA<LocaleProvider>().having(
              (provider) => provider.locale.languageCode,
              'saved language',
              'sw',
            ),
          );
          expect(account.state.currentLang, 'sw');
          await tester.tap(find.text('Usalama'));
          await tester.pumpAndSettle();
          expect(find.text('Nenosiri na kuingia'), findsOneWidget);
          expect(find.text('Password & sign-in'), findsNothing);
          await router.maybePop();
          await tester.pumpAndSettle();
          await tester.tap(find.text('Lugha'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('English'));
          await tester.pumpAndSettle();
          expect(find.text('ACCOUNT SETTINGS'), findsOneWidget);
          await tester.tap(find.text('Security'));
          await tester.pumpAndSettle();
          expect(find.text('Password & sign-in'), findsOneWidget);
          expect(find.byType(AppTabBar), findsNothing);
          expect(repository.rawRequests, 0);
          await router.maybePop();
          await tester.pumpAndSettle();
          expect(find.text('ACCOUNT SETTINGS'), findsOneWidget);
          unawaited(router.pushPath('/account?tab=general'));
          await tester.pumpAndSettle();
        }
        expect(find.text('PROFILE DETAILS'), findsOneWidget);
        expect(find.byType(CustomAppBar), findsOneWidget);
        expect(find.byType(AppTabBar), findsNothing);
        expect(find.byType(ProfileDetailsShimmer), findsOneWidget);
        expect(repository.rawRequests, 1);

        repository.response.complete(const Right(_profile));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('PROFILE DETAILS'), findsOneWidget);
        expect(find.byType(ProfileDetailsShimmer), findsNothing);
        expect(find.byType(EditableDetailsSection), findsOneWidget);
        expect(find.text('Test Member'), findsOneWidget);
        expect(
          tester
              .element(find.byType(EditableDetailsSection))
              .read<AccountBloc>(),
          same(account),
        );
        expect(repository.rawRequests, 1);
        expect(api.countriesRequests, 1);

        unawaited(router.push<void>(const SettingsRoute()));
        await tester.pumpAndSettle();
        expect(find.text('ACCOUNT SETTINGS'), findsOneWidget);
        expect(find.byType(EditableDetailsSection), findsNothing);
        expect(repository.rawRequests, 1);
        unawaited(router.pushPath('/account?tab=unrecognized'));
        await tester.pumpAndSettle();
        expect(find.text('Test Member'), findsOneWidget);
        expect(find.byType(ProfileDetailsShimmer), findsNothing);
        expect(repository.rawRequests, 1);
        await router.maybePop();
        await tester.pumpAndSettle();
        expect(find.text('ACCOUNT SETTINGS'), findsOneWidget);
        await router.maybePop();
        await tester.pumpAndSettle();
        expect(find.text('Test Member'), findsOneWidget);
        expect(repository.rawRequests, 1);
        expect(account.state.profile, isNull);
        account.add(const FetchProfileEvent(force: false));
        await tester.pumpAndSettle();
        expect(account.state.profile?.fullName, 'Standard profile');
        expect(account.state.settingsProfile?.fullName, 'Test Member');
        expect(repository.rawRequests, 1);

        final staleResponse = Completer<Either<Failure, HealthProfile>>();
        repository.rawResponse = staleResponse.future;
        account.add(const FetchProfileEvent(raw: true));
        await tester.pump();
        expect(repository.rawRequests, 2);
        account.add(const ResetAccountEvent());
        await tester.pump();
        staleResponse.complete(const Right(_profile));
        await tester.pumpAndSettle();
        expect(account.state.profile, isNull);
        expect(account.state.settingsProfile, isNull);
      },
    );
  }
}

class _AccountRepository extends Fake implements AccountRepository {
  final response = Completer<Either<Failure, HealthProfile>>();
  late Future<Either<Failure, HealthProfile>> rawResponse = response.future;
  int rawRequests = 0;

  @override
  Future<Either<Failure, NoParams>> changeLanguage(String code) async =>
      Right(NoParams());

  @override
  Future<Either<Failure, HealthProfile>> getProfile({bool raw = false}) {
    if (raw) {
      rawRequests++;
      return rawResponse;
    }
    return Future.value(
      const Right(
        HealthProfile(
          email: '',
          fullName: 'Standard profile',
          phone: '',
          gender: '',
          memberCode: '',
        ),
      ),
    );
  }
}

class _ApiClient extends Fake implements ApiClient {
  int countriesRequests = 0;
  @override
  Future<T> get<T>({
    required String url,
    Map<String, dynamic>? query,
    Options? options,
  }) async {
    if (url == '/api/auth/countries/') countriesRequests++;
    return switch (url) {
      '/api/auth/countries/' =>
        <dynamic>[
              {'code': 'KE', 'name': 'Kenya'},
            ]
            as T,
      '/api/health-exchange/afyaconnect-resync/status/' =>
        <String, dynamic>{} as T,
      '/api/auth/mfa/status/' => <String, dynamic>{'enabled': false} as T,
      _ => throw StateError('Unexpected request $url'),
    };
  }
}

class _Geography extends Fake implements GeographyRemoteDataSource {
  @override
  Future<List<County>> getCounties() async => [];
}
