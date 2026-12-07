import 'package:my_wellness/common/res/l10n.dart';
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
  ValidationException(:final responseMessage) => responseMessage ?? fallback,
  ServerException(:final responseMessage) => responseMessage ?? fallback,
  _ => fallback,
};

enum AccountActionSection { security, privacy, danger }

class AccountSettingsActions extends StatefulWidget {
  const AccountSettingsActions({
    super.key,
    required this.section,
    required this.onReviewSessions,
  });

  final AccountActionSection section;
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
      AccountActionSection.security => _security(),
      AccountActionSection.privacy => _privacy(),
      AccountActionSection.danger => _danger(),
    },
  );

  List<Widget> _security() => [
    ProfileSectionCard(
      icon: Icons.lock_outline_rounded,
      title: AppLocalizations.t(context, 'accountActions.passwordHeading'),
      subtitle: AppLocalizations.t(context, 'accountActions.passwordInfo'),
      children: [
        OutlinedButton(
          onPressed: _busy
              ? null
              : () async {
                  final signOut = _signOutAfterSuccess(
                    AppLocalizations.t(
                      context,
                      'accountActions.passwordUpdated',
                    ),
                  );
                  final changed = await showDialog<bool>(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => AccountInputDialog(
                      title: AppLocalizations.t(
                        context,
                        'accountActions.passwordChange',
                      ),
                      obscuredFields: const {0, 1, 2},
                      description: AppLocalizations.t(
                        context,
                        'accountActions.passwordRule',
                      ),
                      fields: [
                        AppLocalizations.t(
                          context,
                          'accountActions.passwordCurrent',
                        ),
                        AppLocalizations.t(
                          context,
                          'accountActions.passwordNew',
                        ),
                        AppLocalizations.t(
                          context,
                          'accountActions.passwordConfirm',
                        ),
                      ],
                      actionLabel: AppLocalizations.t(
                        context,
                        'accountActions.passwordUpdate',
                      ),
                      busyLabel: AppLocalizations.t(
                        context,
                        'accountActions.updating',
                      ),
                      enabled: (values) =>
                          values[1].isNotEmpty && values[2].isNotEmpty,
                      validate: (values) => values[1].length < 6
                          ? AppLocalizations.t(
                              context,
                              'accountActions.passwordTooShort',
                            )
                          : values[1] != values[2]
                          ? AppLocalizations.t(
                              context,
                              'accountActions.passwordMismatch',
                            )
                          : null,
                      submit: (values) =>
                          _remote.changePassword(values[0], values[1]),
                    ),
                  );
                  if (changed == true) {
                    signOut();
                  }
                },
          child: Text(
            AppLocalizations.t(context, 'accountActions.passwordChange'),
          ),
        ),
      ],
    ),
    const SizedBox(height: AppSpacing.md),
    ProfileSectionCard(
      icon: Icons.verified_user_outlined,
      title: AppLocalizations.t(context, 'accountActions.twoStep'),
      children: const [TwoStepVerification()],
    ),
    const SizedBox(height: AppSpacing.md),
    ProfileSectionCard(
      icon: Icons.devices_outlined,
      title: AppLocalizations.t(context, 'accountActions.devices'),
      subtitle: AppLocalizations.t(context, 'accountActions.currentSession'),
      children: [
        OutlinedButton(
          onPressed: widget.onReviewSessions,
          child: Text(
            AppLocalizations.t(context, 'accountActions.reviewSessions'),
          ),
        ),
      ],
    ),
  ];

  List<Widget> _privacy() => [
    ProfileSectionCard(
      icon: Icons.shield_outlined,
      title: AppLocalizations.t(context, 'accountActions.sharing'),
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
                      child: Text(
                        AppLocalizations.t(
                          context,
                          'accountActions.privacyLoadError',
                        ),
                      ),
                    )
                  : const LinearProgressIndicator();
            }
            return Column(
              children: [
                SwitchListTile(
                  title: Text(
                    AppLocalizations.t(context, 'accountActions.shaSharing'),
                  ),
                  subtitle: Text(
                    AppLocalizations.t(context, 'accountActions.shaInfo'),
                  ),
                  value: _savedPrivacy[_sha] ?? profile.shaDataSharingConsent,
                  onChanged: _savingPrivacy.contains(_sha)
                      ? null
                      : (enabled) => _setPrivacy(
                          _sha,
                          enabled,
                          enabled
                              ? AppLocalizations.t(
                                  context,
                                  'accountActions.shaOn',
                                )
                              : AppLocalizations.t(
                                  context,
                                  'accountActions.shaOff',
                                ),
                        ),
                ),
                SwitchListTile(
                  title: Text(
                    AppLocalizations.t(context, 'accountActions.aggregate'),
                  ),
                  subtitle: Text(
                    AppLocalizations.t(context, 'accountActions.aggregateInfo'),
                  ),
                  value: _savedPrivacy[_analytics] ?? profile.analyticsOptOut,
                  onChanged: _savingPrivacy.contains(_analytics)
                      ? null
                      : (enabled) => _setPrivacy(
                          _analytics,
                          enabled,
                          enabled
                              ? AppLocalizations.t(
                                  context,
                                  'accountActions.aggregateOn',
                                )
                              : AppLocalizations.t(
                                  context,
                                  'accountActions.aggregateOff',
                                ),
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
      title: AppLocalizations.t(context, 'accountActions.downloadData'),
      subtitle: AppLocalizations.t(context, 'accountActions.downloadInfo'),
      children: [
        for (final format in ['json', 'csv']) ...[
          if (format == 'csv') const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: _exportFormat != null ? null : () => _export(format),
            child: Text(
              _exportFormat == format
                  ? AppLocalizations.t(context, 'accountActions.preparing')
                  : AppLocalizations.t(
                      context,
                      'accountActions.downloadFormat',
                      {'format': format.toUpperCase()},
                    ),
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
        AppSnackbar.success(
          context,
          AppLocalizations.t(context, 'accountActions.downloaded'),
        );
      }
    } catch (error) {
      if (mounted) {
        AppSnackbar.error(
          context,
          accountActionError(
            error,
            AppLocalizations.t(context, 'accountActions.downloadError'),
          ),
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
          accountActionError(
            error,
            AppLocalizations.t(context, 'accountActions.privacySaveError'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _savingPrivacy.remove(key));
    }
  }

  List<Widget> _danger() => [
    ProfileSectionCard(
      icon: Icons.logout_rounded,
      title: AppLocalizations.t(context, 'accountActions.signOutHeading'),
      subtitle: AppLocalizations.t(context, 'accountActions.signOutInfo'),
      children: [
        OutlinedButton(
          onPressed: _busy
              ? null
              : () {
                  final signOut = _signOutAfterSuccess(
                    AppLocalizations.t(context, 'accountActions.signedOut'),
                  );
                  _run(
                    () async {
                      await _remote.signOutEverywhere();
                      signOut();
                    },
                    AppLocalizations.t(context, 'accountActions.signOutError'),
                  );
                },
          child: Text(
            _busy
                ? AppLocalizations.t(context, 'accountActions.signingOut')
                : AppLocalizations.t(context, 'accountActions.signOutAll'),
          ),
        ),
      ],
    ),
    const SizedBox(height: AppSpacing.md),
    ProfileSectionCard(
      icon: Icons.delete_outline_rounded,
      title: AppLocalizations.t(context, 'accountActions.delete'),
      subtitle: AppLocalizations.t(context, 'accountActions.deleteInfo'),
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
                child: Text(
                  AppLocalizations.t(
                    context,
                    'accountActions.deleteStatusError',
                  ),
                ),
              );
            }
            final date = snapshot.data;
            if (date != null) {
              final label = DateFormat.yMMMMd(
                Localizations.localeOf(context).languageCode,
              ).format(date.toLocal());
              return Column(
                children: [
                  Text(
                    AppLocalizations.t(
                      context,
                      'accountActions.scheduledHeading',
                    ),
                  ),
                  Text(
                    AppLocalizations.t(context, 'accountActions.deleteDate', {
                      'date': label,
                    }),
                  ),
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () async {
                              await _remote.cancelAccountDeletion();
                              if (!context.mounted) return;
                              _refreshDeletion();
                              AppSnackbar.success(
                                context,
                                AppLocalizations.t(
                                  context,
                                  'accountActions.deleteCancelled',
                                ),
                              );
                            },
                            AppLocalizations.t(
                              context,
                              'accountActions.deleteCancelError',
                            ),
                          ),
                    child: Text(
                      _busy
                          ? AppLocalizations.t(
                              context,
                              'accountActions.cancelling',
                            )
                          : AppLocalizations.t(
                              context,
                              'accountActions.cancelDeletion',
                            ),
                    ),
                  ),
                ],
              );
            }
            return OutlinedButton(
              onPressed: _busy ? null : _confirmDeletion,
              child: Text(AppLocalizations.t(context, 'accountActions.delete')),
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
        title: AppLocalizations.t(context, 'accountActions.deleteTitle'),
        description: AppLocalizations.t(
          context,
          'accountActions.deleteDescription',
        ),
        obscuredFields: const {1},
        fields: [
          AppLocalizations.t(context, 'accountActions.deleteType'),
          AppLocalizations.t(context, 'accountActions.password'),
        ],
        actionLabel: AppLocalizations.t(context, 'accountActions.deleteAction'),
        busyLabel: AppLocalizations.t(context, 'accountActions.scheduling'),
        enabled: (values) => values[0] == 'DELETE' && values[1].isNotEmpty,
        submit: (values) => _remote.requestAccountDeletion(values[1]),
      ),
    );
    if (mounted && scheduled == true) {
      _refreshDeletion();
      AppSnackbar.success(
        context,
        AppLocalizations.t(context, 'accountActions.deleteScheduled'),
      );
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
    this.obscuredFields = const {},
    this.extra,
  });

  final String title, description, actionLabel, busyLabel;
  final List<String> fields;
  final bool Function(List<String>) enabled;
  final String? Function(List<String>)? validate;
  final Future<void> Function(List<String>) submit;
  final bool codeOnly;
  final Set<int> obscuredFields;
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
        _error = accountActionError(
          error,
          AppLocalizations.t(context, 'accountActions.requestError'),
        );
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
                obscureText: widget.obscuredFields.contains(i),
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
          child: Text(AppLocalizations.t(context, 'accountActions.cancel')),
        ),
        FilledButton(
          onPressed: _busy || !widget.enabled(_values) ? null : _submit,
          child: Text(_busy ? widget.busyLabel : widget.actionLabel),
        ),
      ],
    ),
  );
}
