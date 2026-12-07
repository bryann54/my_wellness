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
          pending ? 'Cancel this invitation?' : "End $title's access now?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Yes, remove'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _act(
      () async {
        await _client.delete(url: '$_path$id/', options: ApiClient.protected);
      },
      pending ? 'Invitation cancelled' : 'Access ended',
      'Could not remove them',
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
        .firstWhere((value) => value.isNotEmpty, orElse: () => 'Next of kin');
    final digits = grant['holder_digits']?.toString();
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (contacts.isNotEmpty) Text(contacts),
            Text(pending ? 'Waiting for them' : 'Has access'),
            if (!pending && grant['bp_alerts_enabled'] == true)
              const Text('Gets your blood pressure readings on WhatsApp'),
            if (pending && digits != null) ...[
              const Text(
                'Your 3 digits. Tell them only when they contact you.',
              ),
              Text(digits, style: Theme.of(context).textTheme.headlineSmall),
              const Text(
                "They received a link and 3 digits of their own. They can't accept without yours.",
              ),
            ],
            if (pending && grant['code_locked'] == true)
              const Text('Too many wrong tries. Send a new code to continue.'),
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
                            'New code sent. Your digits have changed too.',
                            'Could not send a new code',
                          ),
                    child: const Text('Send new code'),
                  ),
                TextButton(
                  onPressed: _busy ? null : () => _remove(id, title, pending),
                  child: Text(pending ? 'Cancel invitation' : 'Remove'),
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
          title: 'Add next of kin',
          description:
              "We'll send them an invitation with 3 digits. You'll see the other 3 here, so they can only accept after speaking to you.",
          fields: const ['Phone number', 'Email', 'Their name (optional)'],
          actionLabel: 'Send invitation',
          busyLabel: 'Sending…',
          enabled: (values) =>
              consent &&
              (values[0].trim().isNotEmpty || values[1].trim().isNotEmpty),
          extra: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: consent,
            onChanged: (value) => updateDialog(() => consent = value == true),
            title: const Text(
              'I agree that this person can see everything in my account, including any sexual health, HIV, mental health and cancer records. They can also log vitals, complete assessments, book visits and make payments for me, on this website and on WhatsApp. I can remove them at any time.',
            ),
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
    AppSnackbar.success(context, 'Invitation sent');
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Your next of kin'),
      const Text(
        'Someone you trust can use your account from their own login: see your records, log vitals, complete assessments and make payments for you.',
      ),
      FutureBuilder(
        future: _grants,
        builder: (context, snapshot) {
          if (snapshot.hasError) return _retry();
          final grants = snapshot.data;
          if (grants == null) return const Text('Loading…');
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (grants.isEmpty) const Text("You haven't added anyone yet."),
              for (final grant in grants) _grant(grant),
              if (grants.length >= 3)
                const Text(
                  'You can have up to 3. Remove someone to add another.',
                ),
              OutlinedButton(
                onPressed: _busy || grants.length >= 3 ? null : _invite,
                child: const Text('Add next of kin'),
              ),
            ],
          );
        },
      ),
      const SizedBox(height: 16),
      const Text('Next of kin activity'),
      const Text('What your next of kin did in your account, newest first.'),
      FutureBuilder(
        future: _activity,
        builder: (context, snapshot) {
          if (snapshot.hasError) return _retry();
          final activity = snapshot.data;
          if (activity == null) return const Text('Loading…');
          if (activity.isEmpty) return const Text('Nothing yet.');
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
    child: const Text('Could not load next of kin. Try again.'),
  );
}
