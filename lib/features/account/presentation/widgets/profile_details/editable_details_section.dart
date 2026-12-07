import 'package:my_wellness/common/res/localized_failure.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_wellness/common/res/app_spacing.dart';
import 'package:my_wellness/common/res/colors.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/app_primary_button.dart';
import 'package:my_wellness/core/api_client/client/api_client.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/features/account/domain/entities/health_profile.dart';
import 'package:my_wellness/features/account/presentation/bloc/account_bloc.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/editable/profile_contact_fields.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/editable/profile_location_fields.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/editable/profile_occupation_fields.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/profile_read_only_row.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/profile_section_card.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/profile_connections.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/verified_identity_section.dart';
import 'package:my_wellness/features/geography/domain/entities/constituency.dart';
import 'package:my_wellness/features/geography/domain/entities/county.dart';
import 'package:my_wellness/features/geography/domain/entities/sub_county.dart';
import 'package:my_wellness/features/geography/domain/entities/ward.dart';

class EditableDetailsSection extends StatefulWidget {
  final HealthProfile profile;
  const EditableDetailsSection({super.key, required this.profile});

  @override
  State<EditableDetailsSection> createState() => _EditableDetailsSectionState();
}

class _EditableDetailsSectionState extends State<EditableDetailsSection> {
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _occupationCtrl;
  late String _country = widget.profile.countryOfResidence;
  late Future<List<dynamic>> _countries = _loadCountries();

  County? _county;
  SubCounty? _subCounty;
  Constituency? _constituency;
  Ward? _ward;

  bool _hydrated = false;
  bool _countryChanged = false;

  Future<List<dynamic>> _loadCountries() => getIt<ApiClient>()
      .get<List<dynamic>>(url: '/api/auth/countries/', options: ApiClient.open);

  @override
  void initState() {
    super.initState();
    _phoneCtrl = TextEditingController(text: widget.profile.phone)
      ..addListener(_onChanged);
    _emailCtrl = TextEditingController(text: widget.profile.email)
      ..addListener(_onChanged);
    _occupationCtrl = TextEditingController(text: widget.profile.occupation)
      ..addListener(_onChanged);
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _occupationCtrl.dispose();
    super.dispose();
  }

  void _onChanged() => setState(() {});

  void _hydrate(
    County? county,
    SubCounty? subCounty,
    Constituency? constituency,
    Ward? ward,
  ) {
    if (_hydrated) return;
    setState(() {
      _hydrated = true;
      if (!_countryChanged) {
        _county = county;
        _subCounty = subCounty;
        _constituency = constituency;
        _ward = ward;
      }
    });
  }

  bool get _isDirty {
    final p = widget.profile;
    return _phoneCtrl.text.trim() != p.phone ||
        _country != p.countryOfResidence ||
        (p.email.isEmpty && _emailCtrl.text.trim().isNotEmpty) ||
        _occupationCtrl.text.trim() != p.occupation ||
        (_hydrated &&
            (_county?.name != p.county ||
                _subCounty?.id != p.subCounty ||
                _constituency?.id != p.constituency ||
                _ward?.id != p.ward));
  }

  void _submit() {
    final payload = <String, dynamic>{
      if (_phoneCtrl.text.trim().isNotEmpty) 'phone': _phoneCtrl.text.trim(),
      if (widget.profile.email.isEmpty && _emailCtrl.text.trim().isNotEmpty)
        'email': _emailCtrl.text.trim(),
      'country_of_residence': _country,
      if (_country == 'KE') ...{
        if ((_county?.name ??
                (!_hydrated && !_countryChanged ? widget.profile.county : null))
            case final county? when county.isNotEmpty)
          'county': county,
        'sub_county': _hydrated || _countryChanged
            ? _subCounty?.id
            : widget.profile.subCounty,
        'constituency': _hydrated || _countryChanged
            ? _constituency?.id
            : widget.profile.constituency,
        'ward': _hydrated || _countryChanged ? _ward?.id : widget.profile.ward,
      },
      if (_occupationCtrl.text.trim().isNotEmpty)
        'occupation': _occupationCtrl.text.trim(),
    };
    context.read<AccountBloc>().add(
      UpdateProfileEvent(updatedData: payload, fromSettings: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AccountBloc>().state;
    final isSaving = state.settingsStatus == AccountStatus.updating;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileSectionCard(
          icon: Icons.contact_mail_outlined,
          title: AppLocalizations.t(context, 'profile.contactSection'),
          children: [
            ProfileContactFields(
              profile: widget.profile,
              phoneController: _phoneCtrl,
              emailController: _emailCtrl,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        FutureBuilder<List<dynamic>>(
          future: _countries,
          builder: (context, snapshot) {
            final country = snapshot.data
                ?.whereType<Map>()
                .where((row) => row['code'] == widget.profile.nationalIdCountry)
                .firstOrNull;
            return VerifiedIdentitySection(
              profile: widget.profile,
              issuingCountry: country?['name']?.toString(),
              footer: AfyaConnectSync(
                key: ValueKey(widget.profile.nationalIdNumber),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ProfileSectionCard(
          icon: Icons.location_on_outlined,
          title: AppLocalizations.t(context, 'profileForm.location'),
          children: [
            FutureBuilder<List<dynamic>>(
              future: _countries,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return TextButton(
                    onPressed: () =>
                        setState(() => _countries = _loadCountries()),
                    child: Text(
                      AppLocalizations.t(context, 'profileForm.countriesError'),
                    ),
                  );
                }
                if (!snapshot.hasData) return const LinearProgressIndicator();
                final entries = [
                  for (final row in snapshot.data!.whereType<Map>())
                    if (row['code'] is String && row['name'] is String)
                      DropdownMenuEntry(
                        value: row['code'] as String,
                        label: row['name'] as String,
                      ),
                ];
                return DropdownMenu<String>(
                  label: Text(
                    AppLocalizations.t(context, 'profileForm.country'),
                  ),
                  menuHeight: 320,
                  expandedInsets: EdgeInsets.zero,
                  enableFilter: true,
                  requestFocusOnTap: true,
                  enabled: !isSaving,
                  initialSelection: _country,
                  dropdownMenuEntries: entries,
                  onSelected: (country) {
                    if (country == null || country == _country) return;
                    setState(() {
                      _country = country;
                      _countryChanged = true;
                      _county = null;
                      _subCounty = null;
                      _constituency = null;
                      _ward = null;
                    });
                  },
                );
              },
            ),
            if (_country == 'KE')
              ProfileLocationFields(
                profile: widget.profile,
                enabled: !isSaving,
                county: _county,
                subCounty: _subCounty,
                constituency: _constituency,
                ward: _ward,
                onHydrate: _hydrate,
                onCountyChanged: (c) => setState(() {
                  _county = c;
                  _subCounty = null;
                  _constituency = null;
                  _ward = null;
                }),
                onSubCountyChanged: (s) => setState(() => _subCounty = s),
                onConstituencyChanged: (c) => setState(() {
                  _constituency = c;
                  _ward = null;
                }),
                onWardChanged: (w) => setState(() => _ward = w),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ProfileSectionCard(
          icon: Icons.work_outline_rounded,
          title: AppLocalizations.t(context, 'profileForm.occupationSection'),
          children: [
            ProfileOccupationFields(
              profile: widget.profile,
              occupationController: _occupationCtrl,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ProfileSectionCard(
          icon: Icons.badge_outlined,
          title: AppLocalizations.t(context, 'profileForm.membership'),
          children: [
            ProfileReadOnlyRow(
              label: AppLocalizations.t(context, 'profileForm.memberCode'),
              value: widget.profile.memberCode.isEmpty
                  ? AppLocalizations.t(context, 'profileForm.memberCodeInfo')
                  : widget.profile.memberCode,
            ),
            const SizedBox(height: AppSpacing.md),
            ShaCoverage(profile: widget.profile),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        AppPrimaryButton(
          onPressed: (!_isDirty || isSaving) ? null : _submit,
          color: AppColors.primaryColor,
          borderRadius: 12,
          label: isSaving
              ? AppLocalizations.t(context, 'profileForm.saving')
              : AppLocalizations.getString(context, 'profile.saveChanges'),
        ),
        if (state.settingsStatus == AccountStatus.updated)
          Text(AppLocalizations.t(context, 'profileForm.saved')),
        if (state.settingsFailure case final error?)
          Text(
            localizedFailure(context, error),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }
}
