import 'package:my_wellness/common/res/l10n.dart';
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
        'synced' => AppLocalizations.t(context, 'profileConnections.synced'),
        'unavailable' => AppLocalizations.t(
          context,
          'profileConnections.unavailable',
        ),
        'not_found' when alreadySynced => AppLocalizations.t(
          context,
          'profileConnections.noNewData',
        ),
        'not_found' => AppLocalizations.t(
          context,
          'profileConnections.noRecord',
        ),
        _ => AppLocalizations.t(context, 'profileConnections.syncError'),
      };
      AppSnackbar.info(context, message);
    } catch (error) {
      if (mounted) {
        AppSnackbar.error(
          context,
          accountActionError(
            error,
            AppLocalizations.t(context, 'profileConnections.syncRequestError'),
          ),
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
          ? AppLocalizations.t(context, 'profileConnections.nextSync', {
              'date': localizations.formatFullDate(next),
              'time': localizations.formatTimeOfDay(
                TimeOfDay.fromDateTime(next),
              ),
            })
          : synced
          ? AppLocalizations.t(context, 'profileConnections.syncInfo')
          : AppLocalizations.t(context, 'profileConnections.registryEmpty');
      return ListTile(
        title: Text(
          AppLocalizations.t(context, 'profileConnections.afyaConnect'),
        ),
        subtitle: Text(subtitle),
        trailing: TextButton(
          onPressed: _busy || status['can_resync'] != true
              ? null
              : () => _sync(synced),
          child: Text(
            _busy
                ? AppLocalizations.t(context, 'profileConnections.syncing')
                : synced
                ? AppLocalizations.t(context, 'profileConnections.refresh')
                : AppLocalizations.t(context, 'profileConnections.sync'),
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
          accountActionError(
            error,
            AppLocalizations.t(context, 'profileConnections.shaError'),
          ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppLocalizations.t(context, 'profileConnections.shaCoverage')),
        Text(
          AppLocalizations.t(context, 'profileConnections.shaCoverageIntro'),
        ),
        if (profile.shaNumber.isNotEmpty)
          Text(
            AppLocalizations.t(context, 'profileConnections.shaNumber', {
              'number': profile.shaNumber,
            }),
          ),
        if (profile.shaEligibilityCheckable) ...[
          OutlinedButton(
            onPressed: _busy ? null : _check,
            child: Text(
              _busy
                  ? AppLocalizations.t(context, 'profileConnections.checking')
                  : AppLocalizations.t(context, 'profileConnections.check'),
            ),
          ),
          Text(
            AppLocalizations.t(context, 'profileConnections.onFile', {
              'id': masked,
            }),
          ),
        ] else ...[
          if (id.isNotEmpty &&
              profile.shaBeneficiaryIdType.isNotEmpty &&
              profile.shaBeneficiaryIdType != 'national_id')
            Text(
              AppLocalizations.t(context, 'profileConnections.differentId', {
                'type': switch (profile.shaBeneficiaryIdType) {
                  'passport' => AppLocalizations.t(
                    context,
                    'identityUpdate.passport',
                  ),
                  'maisha_card' => AppLocalizations.t(
                    context,
                    'identityUpdate.maishaCard',
                  ),
                  _ => profile.shaBeneficiaryIdType,
                },
              }),
            ),
          TextField(
            controller: _id,
            enabled: !saving,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: AppLocalizations.t(
                context,
                'profileConnections.nationalIdNumber',
              ),
              hintText: AppLocalizations.t(
                context,
                'profileConnections.idExample',
              ),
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
            child: Text(
              saving
                  ? AppLocalizations.t(context, 'profileConnections.saving')
                  : AppLocalizations.t(context, 'profileConnections.save'),
            ),
          ),
        ],
        if (_result != null) ...[
          if (schemes.isEmpty)
            Text(
              _result!['statusDesc']?.toString() ??
                  AppLocalizations.t(
                    context,
                    'profileConnections.coverageEmpty',
                  ),
            ),
          for (final scheme in schemes)
            Text(
              [
                    scheme['schemeName'],
                    if (scheme['covered'] == true)
                      AppLocalizations.t(context, 'profileConnections.covered')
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
            Text(
              AppLocalizations.t(context, 'profileConnections.memberCrNumber', {
                'number': _result!['memberCrNumber'].toString(),
              }),
            ),
        ],
      ],
    );
  }
}
