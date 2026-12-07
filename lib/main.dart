import 'dart:async';

import 'package:my_wellness/common/helpers/app_router.dart';
import 'package:my_wellness/common/helpers/app_router.gr.dart';
import 'package:my_wellness/common/notifiers/locale_provider.dart';
import 'package:my_wellness/common/notifiers/theme_provider.dart';
import 'package:my_wellness/common/res/app_theme.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/global_bloc_observer.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/core/api_client/interceptors/auth_interceptor.dart';
import 'package:my_wellness/features/account/presentation/bloc/account_bloc.dart';
import 'package:my_wellness/features/appointments/presentation/bloc/appointments_bloc.dart';
import 'package:my_wellness/features/app_lock/presentation/bloc/app_lock_bloc.dart';
import 'package:my_wellness/features/app_lock/presentation/widgets/app_lock_gate.dart';
import 'package:my_wellness/features/assessments/presentation/bloc/assessments_bloc.dart';
import 'package:my_wellness/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:my_wellness/features/auth/presentation/bloc/auth_event.dart';
import 'package:my_wellness/features/auth/presentation/bloc/auth_state.dart';
import 'package:my_wellness/features/geography/presentation/bloc/geography_bloc.dart';
import 'package:my_wellness/features/home/presentation/bloc/home_bloc.dart';
import 'package:my_wellness/features/launch/presentation/bloc/launch_bloc.dart';
import 'package:my_wellness/features/medications/presentation/bloc/medications_bloc.dart';
import 'package:my_wellness/features/notifications/data/notification_service.dart';
import 'package:my_wellness/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:my_wellness/features/notifications/presentation/notification_host.dart';
import 'package:my_wellness/features/vitals/presentation/bloc/vitals_bloc.dart';
import 'package:my_wellness/features/vitals/presentation/bloc/vitals_capture_bloc.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kReleaseMode) {
    await dotenv.load(fileName: 'env/.env');
  } else {
    Bloc.observer = AppGlobalBlocObserver();
    await dotenv.load(fileName: 'env/.dev.env');
  }

  await _configureGoogleMaps();
  await configureDependencies();
  await PackageInfo.fromPlatform();
  await AppLocalizations.preloadSupportedLocales();

  try {
    await getIt<NotificationService>().initialize();
  } catch (_) {
    // Push setup must never prevent the app itself from opening.
  }

  final localeProvider = LocaleProvider()..loadLocale();
  final themeProvider = ThemeProvider()..load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: localeProvider),
        ChangeNotifierProvider.value(value: themeProvider),
        BlocProvider(create: (_) => getIt<AuthBloc>()),
        BlocProvider(create: (_) => getIt<AccountBloc>()),
        BlocProvider(create: (_) => getIt<AppLockBloc>()),
        BlocProvider(create: (_) => getIt<HomeBloc>()),
        BlocProvider(create: (_) => getIt<AssessmentsBloc>()),
        BlocProvider(create: (_) => getIt<GeographyBloc>()),
        BlocProvider(create: (_) => getIt<LaunchBloc>()),
        BlocProvider(create: (_) => getIt<VitalsCaptureBloc>()),
        BlocProvider(create: (_) => getIt<VitalsBloc>()),
        BlocProvider(create: (_) => getIt<AppointmentsBloc>()),
        BlocProvider(create: (_) => getIt<MedicationsBloc>()),
        BlocProvider(create: (_) => getIt<NotificationsBloc>()),
      ],
      child: const MyApp(),
    ),
  );
}

Future<void> _configureGoogleMaps() async {
  if (defaultTargetPlatform != TargetPlatform.iOS) return;

  const platform = MethodChannel('com.legaldefender/maps');

  try {
    await platform.invokeMethod('setApiKey', {
      'apiKey': dotenv.env['GOOGLE_MAPS_API_KEY_IOS'] ?? '',
    });
  } on PlatformException catch (e) {
    debugPrint('Failed to set Google Maps API key: $e');
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  static final _appRouter = AppRouter();
  late final _routerConfig = _appRouter.config();
  late final StreamSubscription<void> _sessionInvalidation;

  @override
  void initState() {
    super.initState();
    _sessionInvalidation = getIt<AuthInterceptor>().sessionInvalidated.listen((
      _,
    ) {
      if (!mounted) return;
      context.read<AuthBloc>().add(const SessionInvalidatedEvent());
      _appRouter.replaceAll([const LoginRoute()]);
    });
  }

  @override
  void dispose() {
    _sessionInvalidation.cancel();
    getIt<NotificationService>().dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>().locale;
    final themeMode = context.watch<ThemeProvider>().mode;

    final brightness = switch (themeMode) {
      ThemeMode.dark => Brightness.dark,
      ThemeMode.light => Brightness.light,
      ThemeMode.system => MediaQuery.of(context).platformBrightness,
    };
    final overlay = brightness == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: MaterialApp.router(
        title: AppLocalizations.getString(context, 'appName'),
        debugShowCheckedModeBanner: false,
        routerConfig: _routerConfig,
        builder: (context, child) {
          if (child == null) return const SizedBox.shrink();
          return BlocListener<AuthBloc, AuthState>(
            listenWhen: (prev, curr) =>
                prev.user?.id != curr.user?.id ||
                (prev.status != curr.status &&
                    curr.status == AuthStatus.unauthenticated),
            listener: (context, state) {
              final account = context.read<AccountBloc>()
                ..add(const ResetAccountEvent());
              if (state.status == AuthStatus.authenticated) {
                account.add(const FetchProfileEvent(force: false));
              }
              if (state.status == AuthStatus.unauthenticated) {
                context.read<AppLockBloc>().add(const AppLockReset());
              }
            },
            child: AppLockGate(
              onLogout: () =>
                  context.read<AuthBloc>().add(const SignOutEvent()),
              child: NotificationHost(router: _appRouter, child: child),
            ),
          );
        },
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('sw')],
        locale: locale,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
      ),
    );
  }
}
