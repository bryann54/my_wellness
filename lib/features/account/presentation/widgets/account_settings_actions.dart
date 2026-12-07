import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:my_wellness/common/res/app_spacing.dart';
import 'package:my_wellness/common/widgets/app_snackbar.dart';
import 'package:my_wellness/common/helpers/app_router.gr.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/core/errors/exceptions.dart';
import 'package:my_wellness/features/account/data/datasources/account_remote_datasource.dart';
import 'package:my_wellness/features/account/presentation/bloc/account_bloc.dart';
import 'package:my_wellness/features/account/presentation/widgets/two_step_verification.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/profile_section_card.dart';
import 'package:my_wellness/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:my_wellness/features/auth/presentation/bloc/auth_event.dart';

String accountActionError(Object error, String fallback) => switch (error) {
  ValidationException(:final message) => message,
  ServerException(:final message) => message ?? fallback,
  NetworkException(:final message) => message ?? fallback,
  _ => fallback,
};

class AccountSettingsActions extends StatefulWidget {
  const AccountSettingsActions({
    super.key,
    required this.section,
    required this.onReviewSessions,
  });

  final String section;
  final VoidCallback onReviewSessions;

  @override
  State<AccountSettingsActions> createState() => _AccountSettingsActionsState();
}

class _AccountSettingsActionsState extends State<AccountSettingsActions> {
  static const _sha = 'sha_data_sharing_consent';
  static const _analytics = 'analytics_opt_out';
  final _remote = getIt<AccountRemoteDataSource>();
  late Future<DateTime?> _deletion = _remote.deletionDate();
  bool _busy = false;
  String? _exportFormat;
  final _savingPrivacy = <String>{};
  final _savedPrivacy = <String, bool>{};

  Future<void> _run(Future<void> Function() action, String fallback) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        AppSnackbar.error(context, accountActionError(error, fallback));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  VoidCallback _signOutAfterSuccess(String message) {
    final auth = context.read<AuthBloc>();
    final router = context.router.root;
    return () {
      if (mounted) AppSnackbar.success(context, message);
      auth.add(const SignOutEvent());
      router.replaceAll([const LoginRoute()]);
    };
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: switch (widget.section) {
      'Security' => _security(),
      'Privacy & your data' => _privacy(),
      _ => _danger(),
    },
  );

  List<Widget> _security() => [
    ProfileSectionCard(
      icon: Icons.lock_outline_rounded,
      title: 'Password & sign-in',
      subtitle: 'Changing your password signs you out on every device.',
      children: [
        OutlinedButton(
          onPressed: _busy
              ? null
              : () async {
                  final signOut = _signOutAfterSuccess(
                    'Password updated. Please sign in with your new password.',
                  );
                  final changed = await showDialog<bool>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => AccountInputDialog(
                      title: 'Change password',
                      description: 'Use at least 6 characters.',
                      fields: const [
                        'Current password',
                        'New password',
                        'Confirm password',
                      ],
                      actionLabel: 'Update password',
                      busyLabel: 'Updating…',
                      enabled: (values) =>
                          values[1].isNotEmpty && values[2].isNotEmpty,
                      validate: (values) => values[1].length < 6
                          ? 'Password must be at least 6 characters.'
                          : values[1] != values[2]
                          ? 'Passwords do not match.'
                          : null,
                      submit: (values) =>
                          _remote.changePassword(values[0], values[1]),
                    ),
                  );
                  if (changed == true) {
                    signOut();
                  }
                },
          child: const Text('Change password'),
        ),
      ],
    ),
    const SizedBox(height: AppSpacing.md),
    const ProfileSectionCard(
      icon: Icons.verified_user_outlined,
      title: 'Two-step verification',
      children: [TwoStepVerification()],
    ),
    const SizedBox(height: AppSpacing.md),
    ProfileSectionCard(
      icon: Icons.devices_outlined,
      title: 'Devices & sessions',
      subtitle: 'Current session · Signed in now.',
      children: [
        OutlinedButton(
          onPressed: widget.onReviewSessions,
          child: const Text('Review sessions'),
        ),
      ],
    ),
  ];

  List<Widget> _privacy() => [
    ProfileSectionCard(
      icon: Icons.shield_outlined,
      title: 'Health information sharing',
      children: [
        BlocBuilder<AccountBloc, AccountState>(
          buildWhen: (previous, current) =>
              previous.settingsProfile != current.settingsProfile ||
              previous.settingsStatus != current.settingsStatus,
          builder: (context, state) {
            final profile = state.settingsProfile;
            if (profile == null) {
              return state.settingsStatus == AccountStatus.error
                  ? TextButton(
                      onPressed: () => context.read<AccountBloc>().add(
                        const FetchProfileEvent(raw: true),
                      ),
                      child: const Text(
                        'Could not load privacy settings. Try again.',
                      ),
                    )
                  : const LinearProgressIndicator();
            }
            return Column(
              children: [
                SwitchListTile(
                  title: const Text('Share my health data with SHA'),
                  subtitle: const Text(
                    'Your logged readings, medications and appointments are shared with Kenya’s Social Health Authority (SHA) to support your care there. On by default; you can turn it off at any time.',
                  ),
                  value: _savedPrivacy[_sha] ?? profile.shaDataSharingConsent,
                  onChanged: _savingPrivacy.contains(_sha)
                      ? null
                      : (enabled) => _setPrivacy(
                          _sha,
                          enabled,
                          enabled
                              ? 'Sharing with SHA is on'
                              : 'Sharing with SHA is off',
                        ),
                ),
                SwitchListTile(
                  title: const Text(
                    'Exclude my activity from aggregate reporting',
                  ),
                  subtitle: const Text(
                    'When on, none of your activity counts towards the anonymous totals on internal reporting dashboards. This never affects your own care or account.',
                  ),
                  value: _savedPrivacy[_analytics] ?? profile.analyticsOptOut,
                  onChanged: _savingPrivacy.contains(_analytics)
                      ? null
                      : (enabled) => _setPrivacy(
                          _analytics,
                          enabled,
                          enabled
                              ? 'Excluded from aggregate reporting'
                              : 'Included in aggregate reporting again',
                        ),
                ),
              ],
            );
          },
        ),
      ],
    ),
    const SizedBox(height: AppSpacing.md),
    ProfileSectionCard(
      icon: Icons.download_outlined,
      title: 'Download your data',
      subtitle: 'Keep your export private. It contains personal information.',
      children: [
        for (final format in ['json', 'csv']) ...[
          if (format == 'csv') const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: _exportFormat != null ? null : () => _export(format),
            child: Text(
              _exportFormat == format
                  ? 'Preparing…'
                  : 'Download ${format.toUpperCase()}',
            ),
          ),
        ],
      ],
    ),
  ];

  Future<void> _export(String format) async {
    setState(() => _exportFormat = format);
    try {
      final saved = await _remote.saveExport(format);
      if (saved && mounted) {
        AppSnackbar.success(context, 'Your data export has downloaded');
      }
    } catch (error) {
      if (mounted) {
        AppSnackbar.error(
          context,
          accountActionError(error, 'Could not generate your data export.'),
        );
      }
    } finally {
      if (mounted) setState(() => _exportFormat = null);
    }
  }

  Future<void> _setPrivacy(String key, bool enabled, String message) async {
    if (_savingPrivacy.contains(key)) return;
    final account = context.read<AccountBloc>();
    setState(() => _savingPrivacy.add(key));
    try {
      final profile = await _remote.setPrivacyPreference(key, enabled);
      if (!account.isClosed && account.state.settingsProfile != null) {
        account.add(const FetchProfileEvent(raw: true));
      }
      if (!mounted) return;
      setState(
        () => _savedPrivacy[key] = key == _sha
            ? profile.shaDataSharingConsent
            : profile.analyticsOptOut,
      );
      AppSnackbar.success(context, message);
    } catch (error) {
      if (mounted) {
        AppSnackbar.error(
          context,
          accountActionError(error, 'Could not update this setting.'),
        );
      }
    } finally {
      if (mounted) setState(() => _savingPrivacy.remove(key));
    }
  }

  List<Widget> _danger() => [
    ProfileSectionCard(
      icon: Icons.logout_rounded,
      title: 'Sign out of other devices',
      subtitle: 'This ends every session, including the one on this device.',
      children: [
        OutlinedButton(
          onPressed: _busy
              ? null
              : () {
                  final signOut = _signOutAfterSuccess(
                    'Signed out of all devices. Please sign in again.',
                  );
                  _run(() async {
                    await _remote.signOutEverywhere();
                    signOut();
                  }, 'Could not sign out of other devices.');
                },
          child: Text(_busy ? 'Signing out…' : 'Sign out everywhere'),
        ),
      ],
    ),
    const SizedBox(height: AppSpacing.md),
    ProfileSectionCard(
      icon: Icons.delete_outline_rounded,
      title: 'Delete account',
      subtitle: 'Your data is permanently deleted 30 days after you confirm.',
      children: [
        FutureBuilder<DateTime?>(
          future: _deletion,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError) {
              return TextButton(
                onPressed: _refreshDeletion,
                child: const Text('Could not load deletion status. Try again.'),
              );
            }
            final date = snapshot.data;
            if (date != null) {
              final label = DateFormat('d MMMM y', 'en').format(date.toLocal());
              return Column(
                children: [
                  const Text('Account scheduled for deletion'),
                  Text(
                    'Your account and all its data will be permanently deleted on $label. You can cancel any time before then.',
                  ),
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _run(() async {
                            await _remote.cancelAccountDeletion();
                            if (!context.mounted) return;
                            _refreshDeletion();
                            AppSnackbar.success(
                              context,
                              'Account deletion cancelled',
                            );
                          }, 'Could not cancel deletion.'),
                    child: Text(_busy ? 'Cancelling…' : 'Cancel deletion'),
                  ),
                ],
              );
            }
            return OutlinedButton(
              onPressed: _busy ? null : _confirmDeletion,
              child: const Text('Delete account'),
            );
          },
        ),
      ],
    ),
  ];

  void _refreshDeletion() => setState(() => _deletion = _remote.deletionDate());

  Future<void> _confirmDeletion() async {
    final scheduled = await showDialog<bool>(
      context: context,
      builder: (_) => AccountInputDialog(
        title: 'Delete your account',
        description:
            'Your account and its data are deleted 30 days after you confirm. Sign in before then to cancel.',
        fields: const ['Type DELETE to confirm', 'Your password'],
        actionLabel: 'Delete my account',
        busyLabel: 'Scheduling…',
        enabled: (values) => values[0] == 'DELETE' && values[1].isNotEmpty,
        submit: (values) => _remote.requestAccountDeletion(values[1]),
      ),
    );
    if (mounted && scheduled == true) {
      _refreshDeletion();
      AppSnackbar.success(context, 'Account deletion scheduled');
    }
  }
}

class AccountInputDialog extends StatefulWidget {
  const AccountInputDialog({
    super.key,
    required this.title,
    required this.description,
    required this.fields,
    required this.actionLabel,
    required this.busyLabel,
    required this.enabled,
    required this.submit,
    this.validate,
    this.codeOnly = false,
    this.extra,
  });

  final String title, description, actionLabel, busyLabel;
  final List<String> fields;
  final bool Function(List<String>) enabled;
  final String? Function(List<String>)? validate;
  final Future<void> Function(List<String>) submit;
  final bool codeOnly;
  final Widget? extra;

  @override
  State<AccountInputDialog> createState() => _AccountInputDialogState();
}

class _AccountInputDialogState extends State<AccountInputDialog> {
  late final _values = List.filled(widget.fields.length, '');
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    final error = widget.validate?.call(_values);
    setState(() {
      _error = error;
      _busy = error == null;
    });
    if (error != null) return;
    try {
      await widget.submit(List.unmodifiable(_values));
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = accountActionError(error, 'Could not complete the request.');
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.description),
            ?widget.extra,
            for (var i = 0; i < widget.fields.length; i++)
              TextField(
                decoration: InputDecoration(labelText: widget.fields[i]),
                enabled: !_busy,
                obscureText: widget.fields[i].toLowerCase().contains(
                  'password',
                ),
                keyboardType: widget.codeOnly ? TextInputType.number : null,
                inputFormatters: widget.codeOnly
                    ? [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ]
                    : null,
                onChanged: (value) => setState(() => _values[i] = value),
              ),
            if (_error case final error?)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy || !widget.enabled(_values) ? null : _submit,
          child: Text(_busy ? widget.busyLabel : widget.actionLabel),
        ),
      ],
    ),
  );
}
