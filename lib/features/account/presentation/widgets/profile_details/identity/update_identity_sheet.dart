import 'package:my_wellness/common/res/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:my_wellness/common/widgets/app_snackbar.dart';
import 'package:my_wellness/core/api_client/client/api_client.dart';
import 'package:my_wellness/core/api_client/endpoints/api_endpoints.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/core/errors/exceptions.dart';
import 'package:my_wellness/features/account/presentation/bloc/account_bloc.dart';
import 'package:my_wellness/features/account/presentation/widgets/account_settings_actions.dart';

class UpdateIdentitySheet extends StatefulWidget {
  const UpdateIdentitySheet({super.key});

  static Future<void> show(BuildContext context) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => const UpdateIdentitySheet(),
    );
    if (updated == true && context.mounted) {
      context.read<AccountBloc>().add(const FetchProfileEvent(raw: true));
      AppSnackbar.success(
        context,
        AppLocalizations.t(context, 'identityUpdate.updated'),
      );
    }
  }

  @override
  State<UpdateIdentitySheet> createState() => _UpdateIdentitySheetState();
}

class _UpdateIdentitySheetState extends State<UpdateIdentitySheet> {
  final _client = getIt<ApiClient>();
  final _id = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _other = TextEditingController();
  String _type = 'national_id';
  String? _gender;
  String? _country;
  DateTime? _birth;
  String? _error;
  bool _manualEnabled = false;
  bool _manualRequested = false;
  bool _canRequestManual = false;
  bool _busy = false;
  Map<String, dynamic>? _verified;
  late final _countries = _client.get<List<dynamic>>(
    url: '/api/auth/countries/',
    options: ApiClient.open,
  );

  bool get _passport => _type == 'passport';
  bool get _manual => _passport || _manualRequested || _manualEnabled;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    try {
      final config = await _client.get<Map<String, dynamic>>(
        url: '/api/auth/app-config/',
        options: ApiClient.open,
      );
      if (mounted) {
        setState(
          () => _manualEnabled =
              config['manual_identity_verification_enabled'] == true,
        );
      }
    } on Exception {
      // A failed configuration lookup leaves manual entry gated.
    }
  }

  @override
  void dispose() {
    for (final controller in [_id, _first, _last, _other]) {
      controller.dispose();
    }
    super.dispose();
  }

  bool get _valid {
    final id = _id.text.trim();
    final compact = id.replaceAll(RegExp(r'[\s-]'), '');
    final validId = _passport
        ? id.length <= 20 &&
              RegExp(r'^[a-zA-Z0-9]{5,20}$').hasMatch(compact) &&
              RegExp(r'\d').hasMatch(compact) &&
              _country != null
        : RegExp(r'^\d{6,10}$').hasMatch(id);
    return validId &&
        (!_manual ||
            (_first.text.trim().isNotEmpty &&
                _last.text.trim().isNotEmpty &&
                _gender != null &&
                _birth != null));
  }

  Future<void> _submit() async {
    final verified = _verified;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final id = _id.text.trim();
      if (verified != null) {
        await _client.post(
          url: ApiEndpoints.updateIdentity,
          payload: {
            'national_id_number': id,
            'identity_verification_id': verified['verification_id'],
          },
          options: ApiClient.protected,
        );
        if (mounted) Navigator.of(context).pop(true);
        return;
      }
      final result = await _client.post<Map<String, dynamic>>(
        url: _manual ? '/api/auth/verify-id/manual/' : ApiEndpoints.authKyc,
        payload: {
          'id_type': _type,
          'id_number': id,
          if (_manual) ...{
            'first_name': _first.text.trim(),
            'last_name': _last.text.trim(),
            'other_name': _other.text.trim(),
            'gender': _gender,
            'date_of_birth': DateFormat('yyyy-MM-dd').format(_birth!),
            if (_passport) 'id_country': _country,
          },
        },
        options: ApiClient.protected,
      );
      if (result['verification_id'] is! String) {
        throw ServerException();
      }
      if (mounted) setState(() => _verified = result);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = accountActionError(
          error,
          verified == null
              ? AppLocalizations.t(context, 'identityUpdate.verifyError')
              : AppLocalizations.t(context, 'identityUpdate.updateError'),
        );
        _canRequestManual =
            error is ValidationException &&
            {
              'identity_not_found',
              'identity_lookup_unavailable',
            }.contains(error.code);
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _resetLookup() {
    _error = null;
    _manualRequested = false;
    _canRequestManual = false;
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final latest = DateTime(now.year - 18, now.month, now.day);
    final date = await showDatePicker(
      context: context,
      initialDate: _birth ?? latest,
      firstDate: DateTime(1900),
      lastDate: latest,
      initialDatePickerMode: DatePickerMode.year,
    );
    if (mounted && date != null) setState(() => _birth = date);
  }

  @override
  Widget build(BuildContext context) {
    final verified = _verified;
    final international = PlatformDispatcherLocale.regionOutsideKenya(context);
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(AppLocalizations.t(context, 'identityUpdate.title')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (verified != null) ...[
                Text(AppLocalizations.t(context, 'identityUpdate.verified')),
                Text(
                  AppLocalizations.t(context, 'identityUpdate.verifiedName', {
                    'name': [
                      verified['first_name'],
                      verified['last_name'],
                    ].whereType<String>().join(' '),
                  }),
                ),
                Text(
                  AppLocalizations.t(context, 'identityUpdate.verifiedGender', {
                    'gender': verified['gender']?.toString() ?? '',
                  }),
                ),
                Text(
                  AppLocalizations.t(
                    context,
                    'identityUpdate.verifiedBirthDate',
                    {'date': verified['date_of_birth']?.toString() ?? ''},
                  ),
                ),
              ] else ...[
                Text(AppLocalizations.t(context, 'identityUpdate.intro')),
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.t(
                      context,
                      'identityUpdate.type',
                    ),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'national_id',
                      child: Text(
                        AppLocalizations.t(
                          context,
                          'identityUpdate.nationalId',
                        ),
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'maisha_card',
                      child: Text(
                        AppLocalizations.t(
                          context,
                          'identityUpdate.maishaCard',
                        ),
                      ),
                    ),
                    if (international)
                      DropdownMenuItem(
                        value: 'passport',
                        child: Text(
                          AppLocalizations.t(
                            context,
                            'identityUpdate.passport',
                          ),
                        ),
                      ),
                  ],
                  onChanged: _busy
                      ? null
                      : (type) => setState(() {
                          _type = type!;
                          _resetLookup();
                        }),
                ),
                _field(
                  _id,
                  switch (_type) {
                    'passport' => AppLocalizations.t(
                      context,
                      'identityUpdate.passportNumber',
                    ),
                    'maisha_card' => AppLocalizations.t(
                      context,
                      'identityUpdate.maishaNumber',
                    ),
                    _ => AppLocalizations.t(
                      context,
                      'identityUpdate.nationalIdNumber',
                    ),
                  },
                  keyboard: _passport
                      ? TextInputType.text
                      : TextInputType.number,
                  onChanged: (_) => setState(_resetLookup),
                ),
                if (_passport)
                  FutureBuilder<List<dynamic>>(
                    future: _countries,
                    builder: (context, snapshot) => DropdownMenu<String>(
                      expandedInsets: EdgeInsets.zero,
                      label: Text(
                        AppLocalizations.t(
                          context,
                          'identityUpdate.passportCountry',
                        ),
                      ),
                      enableFilter: true,
                      requestFocusOnTap: true,
                      enabled: !_busy && snapshot.hasData,
                      dropdownMenuEntries: [
                        for (final row
                            in (snapshot.data ?? []).whereType<Map>())
                          DropdownMenuEntry(
                            value: row['code'] as String,
                            label: row['name'] as String,
                          ),
                      ],
                      onSelected: (country) =>
                          setState(() => _country = country),
                    ),
                  ),
                if (_manual) ...[
                  _field(
                    _first,
                    AppLocalizations.t(context, 'identityUpdate.firstName'),
                  ),
                  _field(
                    _last,
                    AppLocalizations.t(context, 'identityUpdate.surname'),
                  ),
                  _field(
                    _other,
                    AppLocalizations.t(context, 'identityUpdate.otherName'),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: _gender,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.t(
                        context,
                        'identityUpdate.gender',
                      ),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'female',
                        child: Text(
                          AppLocalizations.t(context, 'identityUpdate.female'),
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'male',
                        child: Text(
                          AppLocalizations.t(context, 'identityUpdate.male'),
                        ),
                      ),
                    ],
                    onChanged: _busy
                        ? null
                        : (gender) => setState(() => _gender = gender),
                  ),
                  TextButton(
                    onPressed: _busy ? null : _pickBirthDate,
                    child: Text(
                      _birth == null
                          ? AppLocalizations.t(
                              context,
                              'identityUpdate.dateOfBirth',
                            )
                          : DateFormat.yMMMd(
                              Localizations.localeOf(context).languageCode,
                            ).format(_birth!),
                    ),
                  ),
                ],
              ],
              if (_error case final error?) Text(error),
              if (_canRequestManual && !_manual && verified == null)
                TextButton(
                  onPressed: () => setState(() => _manualRequested = true),
                  child: Text(
                    AppLocalizations.t(context, 'identityUpdate.selfEnter'),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy
                ? null
                : () {
                    if (verified == null) {
                      Navigator.of(context).pop();
                    } else {
                      setState(() {
                        _verified = null;
                        for (final controller in [_id, _first, _last, _other]) {
                          controller.clear();
                        }
                        _gender = null;
                        _country = null;
                        _birth = null;
                        _resetLookup();
                      });
                    }
                  },
            child: Text(
              verified == null
                  ? AppLocalizations.t(context, 'identityUpdate.cancel')
                  : AppLocalizations.t(context, 'identityUpdate.differentId'),
            ),
          ),
          FilledButton(
            onPressed: _busy || (verified == null && !_valid) ? null : _submit,
            child: Text(
              verified == null
                  ? _busy
                        ? AppLocalizations.t(
                            context,
                            'identityUpdate.verifying',
                          )
                        : AppLocalizations.t(context, 'identityUpdate.verify')
                  : _busy
                  ? AppLocalizations.t(context, 'identityUpdate.applying')
                  : AppLocalizations.t(context, 'identityUpdate.apply'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType? keyboard,
    ValueChanged<String>? onChanged,
  }) => TextField(
    controller: controller,
    decoration: InputDecoration(labelText: label),
    keyboardType: keyboard,
    enabled: !_busy,
    onChanged: onChanged ?? (_) => setState(() {}),
  );
}

class PlatformDispatcherLocale {
  static bool regionOutsideKenya(BuildContext context) {
    final region = View.of(context).platformDispatcher.locale.countryCode;
    return region != null && region != 'KE';
  }
}
