import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:my_wellness/common/helpers/app_router.gr.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/app_snackbar.dart';
import 'package:my_wellness/features/app_lock/presentation/bloc/app_lock_bloc.dart';
import 'package:my_wellness/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:my_wellness/features/auth/presentation/bloc/auth_state.dart';
import 'package:my_wellness/features/notifications/domain/entities/app_notification.dart';
import 'package:my_wellness/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

class NotificationHost extends StatefulWidget {
  final Widget child;
  final StackRouter router;
  const NotificationHost({
    super.key,
    required this.router,
    required this.child,
  });

  @override
  State<NotificationHost> createState() => _NotificationHostState();
}

class _NotificationHostState extends State<NotificationHost>
    with WidgetsBindingObserver {
  Uri? _pendingRoute;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<NotificationsBloc>().add(const RefreshPermissionEvent());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (p, c) => p.status != c.status || p.user?.id != c.user?.id,
      listener: (context, state) {
        final bloc = context.read<NotificationsBloc>();

        if (state.status == AuthStatus.authenticated) {
          final userId = state.user?.id;
          if (userId == null || userId.isEmpty) return;
          bloc.add(RegisterIdentityEvent(userId: userId));
          _openPendingRoute(context);
        } else if (state.status == AuthStatus.unauthenticated) {
          _pendingRoute = null;
          bloc.add(const ClearIdentityEvent());
        }
      },
      child: BlocListener<AppLockBloc, AppLockState>(
        listenWhen: (previous, current) =>
            previous.isLocked && !current.isLocked,
        listener: (context, _) => _openPendingRoute(context),
        child: BlocListener<NotificationsBloc, NotificationsState>(
          listenWhen: (p, c) => p.pending != c.pending,
          listener: (context, state) {
            final n = state.pending;
            if (n == null) return;
            _present(context, n);
          },
          child: widget.child,
        ),
      ),
    );
  }

  void _present(BuildContext context, AppNotification n) {
    final bloc = context.read<NotificationsBloc>();

    if (n.openedByUser) {
      _route(context, n.route);
    } else {
      AppSnackbar.show(
        context,
        message: n.body.isEmpty ? n.title : '${n.title}\n${n.body}',
        actionLabel: AppLocalizations.t(context, 'common.open'),
        onAction: () => _route(context, n.route),
      );
    }

    bloc.add(const NotificationTappedEvent());
  }

  void _openPendingRoute(BuildContext context) {
    final pending = _pendingRoute;
    if (pending != null) _route(context, pending);
  }

  Future<void> _route(BuildContext context, Uri route) async {
    final auth = context.read<AuthBloc>();
    final status = auth.state.status;
    if (status == AuthStatus.initial ||
        status == AuthStatus.loading ||
        (status == AuthStatus.authenticated &&
            context.read<AppLockBloc>().state.isLocked)) {
      _pendingRoute = route;
      return;
    }
    if (auth.state.status != AuthStatus.authenticated) return;
    _pendingRoute = null;

    // These linked flows live on the web until their native screens are ready.
    final api = Uri.tryParse(dotenv.env['BASE_URL'] ?? '');
    final webHost = switch (api?.host) {
      'staging-api.mywellnesshealth.co.ke' => 'staging.mywellnesshealth.co.ke',
      'api.mywellnesshealth.co.ke' => 'mywellnesshealth.co.ke',
      _ => null,
    };
    if (route.path != '/dashboard' && webHost != null) {
      final destination = Uri.https(webHost).resolveUri(route);
      try {
        if (await launchUrl(
          destination,
          mode: LaunchMode.externalApplication,
        )) {
          return;
        }
      } on PlatformException {
        // Keep the Dashboard available if the system browser cannot open.
      }
    }
    if (mounted && auth.state.status == AuthStatus.authenticated) {
      await widget.router.navigate(const MainRoute(children: [HomeRoute()]));
    }
  }
}
