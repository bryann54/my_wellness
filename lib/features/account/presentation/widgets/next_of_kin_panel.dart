import 'package:my_wellness/common/res/l10n.dart';
import 'package:flutter/material.dart';
import 'package:my_wellness/common/widgets/app_snackbar.dart';
import 'package:my_wellness/core/api_client/client/api_client.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/features/account/presentation/widgets/account_settings_actions.dart';

class NextOfKinPanel extends StatefulWidget {
  const NextOfKinPanel({super.key});

  @override
  State<NextOfKinPanel> createState() => _NextOfKinPanelState();
}

class _NextOfKinPanelState extends State<NextOfKinPanel> {
  static const _path = '/api/next-of-kin/';
  final _client = getIt<ApiClient>();
  late var _grants = _load(_path);
  late var _activity = _load('${_path}activity/');
  bool _busy = false;

  Future<List<Map<String, dynamic>>> _load(String url) async {
    final rows = await _client.get<List<dynamic>>(
      url: url,
      options: ApiClient.protected,
    );
    return rows.map((row) => Map<String, dynamic>.from(row as Map)).toList();
  }

  void _refresh() => setState(() {
    _grants = _load(_path);
    _activity = _load('${_path}activity/');
  });

  Future<void> _act(
    Future<void> Function() action,
    String success,
    String fallback,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      _refresh();
      AppSnackbar.success(context, success);
    } catch (error) {
      if (mounted) {
        AppSnackbar.error(context, accountActionError(error, fallback));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(String id, String title, bool pending) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          pending
              ? AppLocalizations.t(context, 'kinSettings.cancelInviteQuestion')
              : AppLocalizations.t(context, 'kinSettings.endAccess', {
                  'name': title,
                }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(AppLocalizations.t(context, 'kinSettings.keep')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              AppLocalizations.t(context, 'kinSettings.removeConfirm'),
            ),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _act(
      () async {
        await _client.delete(url: '$_path$id/', options: ApiClient.protected);
      },
      pending
          ? AppLocalizations.t(context, 'kinSettings.inviteCancelled')
          : AppLocalizations.t(context, 'kinSettings.accessEnded'),
      AppLocalizations.t(context, 'kinSettings.removeError'),
    );
  }

  Widget _grant(Map<String, dynamic> grant) {
    final id = Uri.encodeComponent(grant['id'] as String);
    final pending = grant['status'] == 'pending';
    final contacts = [
      grant['phone'],
      grant['email'],
    ].whereType<String>().where((value) => value.isNotEmpty).join(' · ');
    final title = [grant['name'], grant['kin_name'], contacts]
        .whereType<String>()
        .firstWhere(
          (value) => value.isNotEmpty,
          orElse: () => AppLocalizations.t(context, 'kinSettings.fallbackName'),
        );
    final digits = grant['holder_digits']?.toString();
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (contacts.isNotEmpty) Text(contacts),
            Text(
              pending
                  ? AppLocalizations.t(context, 'kinSettings.waiting')
                  : AppLocalizations.t(context, 'kinSettings.hasAccess'),
            ),
            if (!pending && grant['bp_alerts_enabled'] == true)
              Text(AppLocalizations.t(context, 'kinSettings.bpAlerts')),
            if (pending && digits != null) ...[
              Text(AppLocalizations.t(context, 'kinSettings.holderCode')),
              Text(digits, style: Theme.of(context).textTheme.headlineSmall),
              Text(AppLocalizations.t(context, 'kinSettings.recipientCode')),
            ],
            if (pending && grant['code_locked'] == true)
              Text(AppLocalizations.t(context, 'kinSettings.locked')),
            Wrap(
              children: [
                if (pending)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _act(
                            () async {
                              await _client.post(
                                url: '$_path$id/resend/',
                                options: ApiClient.protected,
                              );
                            },
                            AppLocalizations.t(context, 'kinSettings.resent'),
                            AppLocalizations.t(
                              context,
                              'kinSettings.resendError',
                            ),
                          ),
                    child: Text(
                      AppLocalizations.t(context, 'kinSettings.resend'),
                    ),
                  ),
                TextButton(
                  onPressed: _busy ? null : () => _remove(id, title, pending),
                  child: Text(
                    pending
                        ? AppLocalizations.t(
                            context,
                            'kinSettings.cancelInvite',
                          )
                        : AppLocalizations.t(context, 'kinSettings.remove'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _invite() async {
    var consent = false;
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (context, updateDialog) => AccountInputDialog(
          title: AppLocalizations.t(context, 'kinSettings.add'),
          description: AppLocalizations.t(context, 'kinSettings.inviteInfo'),
          fields: [
            AppLocalizations.t(context, 'kinSettings.phone'),
            AppLocalizations.t(context, 'kinSettings.email'),
            AppLocalizations.t(context, 'kinSettings.name'),
          ],
          actionLabel: AppLocalizations.t(context, 'kinSettings.send'),
          busyLabel: AppLocalizations.t(context, 'kinSettings.sending'),
          enabled: (values) =>
              consent &&
              (values[0].trim().isNotEmpty || values[1].trim().isNotEmpty),
          extra: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: consent,
            onChanged: (value) => updateDialog(() => consent = value == true),
            title: Text(AppLocalizations.t(context, 'kinSettings.consent')),
          ),
          submit: (values) async {
            await _client.post(
              url: _path,
              payload: {
                'consent': consent,
                if (values[0].trim().isNotEmpty) 'phone': values[0].trim(),
                if (values[1].trim().isNotEmpty) 'email': values[1].trim(),
                if (values[2].trim().isNotEmpty) 'name': values[2].trim(),
              },
              options: ApiClient.protected,
            );
          },
        ),
      ),
    );
    if (!mounted || result != true) return;
    _refresh();
    AppSnackbar.success(
      context,
      AppLocalizations.t(context, 'kinSettings.invited'),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(AppLocalizations.t(context, 'kinSettings.heading')),
      Text(AppLocalizations.t(context, 'kinSettings.intro')),
      FutureBuilder(
        future: _grants,
        builder: (context, snapshot) {
          if (snapshot.hasError) return _retry();
          final grants = snapshot.data;
          if (grants == null) {
            return Text(AppLocalizations.t(context, 'kinSettings.loading'));
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (grants.isEmpty)
                Text(AppLocalizations.t(context, 'kinSettings.empty')),
              for (final grant in grants) _grant(grant),
              if (grants.length >= 3)
                Text(AppLocalizations.t(context, 'kinSettings.limit')),
              OutlinedButton(
                onPressed: _busy || grants.length >= 3 ? null : _invite,
                child: Text(AppLocalizations.t(context, 'kinSettings.add')),
              ),
            ],
          );
        },
      ),
      const SizedBox(height: 16),
      Text(AppLocalizations.t(context, 'kinSettings.activity')),
      Text(AppLocalizations.t(context, 'kinSettings.activityIntro')),
      FutureBuilder(
        future: _activity,
        builder: (context, snapshot) {
          if (snapshot.hasError) return _retry();
          final activity = snapshot.data;
          if (activity == null) {
            return Text(AppLocalizations.t(context, 'kinSettings.loading'));
          }
          if (activity.isEmpty) {
            return Text(
              AppLocalizations.t(context, 'kinSettings.emptyActivity'),
            );
          }
          final dates = MaterialLocalizations.of(context);
          return Column(
            children: [
              for (final entry in activity)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry['text']?.toString() ?? ''),
                  subtitle: switch (DateTime.tryParse(
                    entry['at']?.toString() ?? '',
                  )?.toLocal()) {
                    final at? => Text(
                      '${dates.formatShortDate(at)}, ${dates.formatTimeOfDay(TimeOfDay.fromDateTime(at))}',
                    ),
                    null => null,
                  },
                ),
            ],
          );
        },
      ),
    ],
  );

  Widget _retry() => TextButton(
    onPressed: _refresh,
    child: Text(AppLocalizations.t(context, 'kinSettings.loadError')),
  );
}
