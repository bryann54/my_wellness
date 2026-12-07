import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_wellness/common/widgets/app_snackbar.dart';
import 'package:my_wellness/core/api_client/client/api_client.dart';
import 'package:my_wellness/core/api_client/endpoints/api_endpoints.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/features/account/domain/entities/health_profile.dart';
import 'package:my_wellness/features/account/presentation/bloc/account_bloc.dart';
import 'package:my_wellness/features/account/presentation/widgets/account_settings_actions.dart';

class AfyaConnectSync extends StatefulWidget {
  const AfyaConnectSync({super.key});

  @override
  State<AfyaConnectSync> createState() => _AfyaConnectSyncState();
}

class _AfyaConnectSyncState extends State<AfyaConnectSync> {
  final _client = getIt<ApiClient>();
  late Future<Map<String, dynamic>> _status = _load();
  bool _busy = false;

  Future<Map<String, dynamic>> _load() => _client.get(
    url: ApiEndpoints.afyaConnectResyncStatus,
    options: ApiClient.protected,
  );

  Future<void> _sync(bool alreadySynced) async {
    setState(() => _busy = true);
    try {
      final response = await _client.post<Map<String, dynamic>>(
        url: ApiEndpoints.afyaConnectResync,
        options: ApiClient.protected,
      );
      if (!mounted) return;
      final message = switch (response['status']) {
        'synced' => 'Synced with AfyaConnect. Your details are now up to date.',
        'unavailable' =>
          "We couldn't reach AfyaConnect just now. Nothing has changed, so please try again shortly.",
        'not_found' when alreadySynced =>
          'AfyaConnect has no newer data right now. Your existing details are unchanged.',
        'not_found' =>
          "AfyaConnect doesn't have a matching record yet. If you've just registered for SHA, this can take a little time. Try again later.",
        _ => 'Could not sync with AfyaConnect.',
      };
      AppSnackbar.info(context, message);
    } catch (error) {
      if (mounted) {
        AppSnackbar.error(
          context,
          accountActionError(error, 'Could not sync with AfyaConnect'),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _status = _load();
          _busy = false;
        });
        context.read<AccountBloc>().add(const FetchProfileEvent(raw: true));
      }
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _status,
    builder: (context, snapshot) {
      final status = snapshot.data;
      if (status == null || status['has_national_id'] != true) {
        return const SizedBox.shrink();
      }
      final next = DateTime.tryParse(
        status['next_eligible_at']?.toString() ?? '',
      )?.toLocal();
      final synced = status['already_synced'] == true;
      final localizations = MaterialLocalizations.of(context);
      final subtitle = next != null
          ? 'You can sync again on ${localizations.formatFullDate(next)} at ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(next))}.'
          : synced
          ? 'Keep your dependants, phone number and address current.'
          : "No Client Registry record found yet. Try again if you've just registered for SHA.";
      return ListTile(
        title: const Text('AfyaConnect sync'),
        subtitle: Text(subtitle),
        trailing: TextButton(
          onPressed: _busy || status['can_resync'] != true
              ? null
              : () => _sync(synced),
          child: Text(
            _busy
                ? 'Syncing…'
                : synced
                ? 'Refresh'
                : 'Sync',
          ),
        ),
      );
    },
  );
}

class ShaCoverage extends StatefulWidget {
  const ShaCoverage({super.key, required this.profile});

  final HealthProfile profile;

  @override
  State<ShaCoverage> createState() => _ShaCoverageState();
}

class _ShaCoverageState extends State<ShaCoverage> {
  late final _id = TextEditingController(text: widget.profile.shaBeneficiaryId);
  bool _busy = false;
  Map<String, dynamic>? _result;

  @override
  void dispose() {
    _id.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    setState(() => _busy = true);
    try {
      final result = await getIt<ApiClient>().get<Map<String, dynamic>>(
        url: ApiEndpoints.healthExchangeShaEligibility,
        options: ApiClient.protected,
      );
      if (mounted) setState(() => _result = result);
    } catch (error) {
      if (mounted) {
        AppSnackbar.error(
          context,
          accountActionError(error, 'Could not check SHA eligibility'),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final id = profile.shaBeneficiaryId;
    final saving = context.select(
      (AccountBloc bloc) => bloc.state.settingsStatus == AccountStatus.updating,
    );
    final masked = id.length <= 4
        ? '••••'
        : '${id.substring(0, 2)}••••${id.substring(id.length - 2)}';
    final schemes =
        (_result?['schemes'] as List?)?.whereType<Map>() ?? const <Map>[];
    final number = profile.shaNumber.isEmpty
        ? ''
        : ' SHA number: ${profile.shaNumber}.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('SHA coverage'),
        Text(
          'Check your Social Health Authority (SHA) coverage using the National ID on file.$number',
        ),
        if (profile.shaEligibilityCheckable) ...[
          OutlinedButton(
            onPressed: _busy ? null : _check,
            child: Text(_busy ? 'Checking…' : 'Check SHA eligibility'),
          ),
          Text('National ID on file: $masked'),
        ] else ...[
          if (id.isNotEmpty &&
              profile.shaBeneficiaryIdType.isNotEmpty &&
              profile.shaBeneficiaryIdType != 'national_id')
            Text(
              'Your account has a ${profile.shaBeneficiaryIdType} on file, but eligibility checks only work with a National ID. Enter one below to enable this.',
            ),
          TextField(
            controller: _id,
            enabled: !saving,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'National ID number',
              hintText: 'e.g. 12345678',
            ),
            onChanged: (_) => setState(() {}),
          ),
          OutlinedButton(
            onPressed: saving || _id.text.trim().isEmpty
                ? null
                : () {
                    context.read<AccountBloc>().add(
                      UpdateProfileEvent(
                        fromSettings: true,
                        updatedData: {
                          'sha_beneficiary_id': _id.text.trim(),
                          'sha_beneficiary_id_type': 'national_id',
                        },
                      ),
                    );
                  },
            child: Text(saving ? 'Saving…' : 'Save'),
          ),
        ],
        if (_result != null) ...[
          if (schemes.isEmpty)
            Text(
              _result!['statusDesc']?.toString() ??
                  'SHA returned no coverage details.',
            ),
          for (final scheme in schemes)
            Text(
              [
                    scheme['schemeName'],
                    if (scheme['covered'] == true)
                      'Covered'
                    else ...[
                      scheme['message'],
                      scheme['possibleSolution'],
                    ],
                  ]
                  .whereType<String>()
                  .where((line) => line.isNotEmpty)
                  .join(' · '),
            ),
          if ((_result!['memberCrNumber']?.toString() ?? '').isNotEmpty)
            Text("Member CR number: ${_result!['memberCrNumber']}"),
        ],
      ],
    );
  }
}
