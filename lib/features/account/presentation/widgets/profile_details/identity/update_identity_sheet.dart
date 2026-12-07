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
      AppSnackbar.success(context, 'Identity updated');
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
        throw ServerException('Could not verify this ID');
      }
      if (mounted) setState(() => _verified = result);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = accountActionError(
          error,
          verified == null
              ? 'Could not verify this ID'
              : 'Could not update your identity',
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
        title: const Text('Update your identity'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (verified != null) ...[
                const Text('ID verified'),
                Text(
                  "Name: ${verified['first_name'] ?? ''} ${verified['last_name'] ?? ''}",
                ),
                Text("Gender: ${verified['gender'] ?? ''}"),
                Text("Date of birth: ${verified['date_of_birth'] ?? ''}"),
              ] else ...[
                const Text(
                  "We'll verify your name, gender, and date of birth against your ID again.",
                ),
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'ID type'),
                  items: [
                    const DropdownMenuItem(
                      value: 'national_id',
                      child: Text('National ID'),
                    ),
                    const DropdownMenuItem(
                      value: 'maisha_card',
                      child: Text('Maisha Card'),
                    ),
                    if (international)
                      const DropdownMenuItem(
                        value: 'passport',
                        child: Text('Passport'),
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
                    'passport' => 'Passport number',
                    'maisha_card' => 'Maisha Number',
                    _ => 'National ID number',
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
                      label: const Text('Country that issued your passport'),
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
                  _field(_first, 'First name'),
                  _field(_last, 'Surname'),
                  _field(_other, 'Other name (optional)'),
                  DropdownButtonFormField<String>(
                    initialValue: _gender,
                    decoration: const InputDecoration(labelText: 'Gender'),
                    items: const [
                      DropdownMenuItem(value: 'female', child: Text('Female')),
                      DropdownMenuItem(value: 'male', child: Text('Male')),
                    ],
                    onChanged: _busy
                        ? null
                        : (gender) => setState(() => _gender = gender),
                  ),
                  TextButton(
                    onPressed: _busy ? null : _pickBirthDate,
                    child: Text(
                      _birth == null
                          ? 'Date of birth'
                          : DateFormat.yMMMd().format(_birth!),
                    ),
                  ),
                ],
              ],
              if (_error case final error?) Text(error),
              if (_canRequestManual && !_manual && verified == null)
                TextButton(
                  onPressed: () => setState(() => _manualRequested = true),
                  child: const Text('Enter my details myself'),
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
            child: Text(verified == null ? 'Cancel' : 'Use a different ID'),
          ),
          FilledButton(
            onPressed: _busy || (verified == null && !_valid) ? null : _submit,
            child: Text(
              verified == null
                  ? _busy
                        ? 'Verifying…'
                        : 'Verify ID'
                  : _busy
                  ? 'Applying…'
                  : 'Apply',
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
