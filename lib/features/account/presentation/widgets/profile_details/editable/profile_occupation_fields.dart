import 'package:my_wellness/common/res/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_wellness/common/res/app_spacing.dart';
import 'package:my_wellness/common/widgets/soft_input.dart';
import 'package:my_wellness/features/account/domain/entities/health_profile.dart';

class ProfileOccupationFields extends StatefulWidget {
  final HealthProfile profile;
  final TextEditingController occupationController;

  const ProfileOccupationFields({
    super.key,
    required this.profile,
    required this.occupationController,
  });

  @override
  State<ProfileOccupationFields> createState() =>
      _ProfileOccupationFieldsState();
}

class _ProfileOccupationFieldsState extends State<ProfileOccupationFields> {
  static const _careers = {
    'Teacher': 'occupationOptions.teacher',
    'Nurse': 'occupationOptions.nurse',
    'Doctor': 'occupationOptions.doctor',
    'Clinical Officer': 'occupationOptions.clinicalOfficer',
    'Pharmacist': 'occupationOptions.pharmacist',
    'Farmer': 'occupationOptions.farmer',
    'Driver': 'occupationOptions.driver',
    'Boda Boda Rider': 'occupationOptions.bodaRider',
    'Shopkeeper / Trader': 'occupationOptions.trader',
    'Accountant': 'occupationOptions.accountant',
    'Engineer': 'occupationOptions.engineer',
    'Software Developer / IT': 'occupationOptions.it',
    'Police Officer': 'occupationOptions.police',
    'Civil Servant': 'occupationOptions.civilServant',
    'Mechanic': 'occupationOptions.mechanic',
    'Electrician': 'occupationOptions.electrician',
    'Tailor': 'occupationOptions.tailor',
    'Hairdresser / Barber': 'occupationOptions.hairdresser',
    'Construction Worker': 'occupationOptions.construction',
    'Security Guard': 'occupationOptions.security',
    'Sales / Marketing': 'occupationOptions.sales',
    'Domestic Worker': 'occupationOptions.domestic',
    'Lawyer': 'occupationOptions.lawyer',
    'Banker': 'occupationOptions.banker',
    'Social Worker': 'occupationOptions.socialWorker',
    'Journalist / Media': 'occupationOptions.journalist',
    'Artisan / Fundi': 'occupationOptions.artisan',
    'Casual Laborer': 'occupationOptions.casual',
    'Entrepreneur / Business Owner': 'occupationOptions.entrepreneur',
    'Other': 'occupationOptions.other',
  };

  late String? _selection = widget.profile.occupation.isEmpty
      ? null
      : _careers.containsKey(widget.profile.occupation)
      ? widget.profile.occupation
      : 'Other';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownMenu<String>(
          key: ValueKey((_selection, Localizations.localeOf(context))),
          label: Text(AppLocalizations.t(context, 'profileOccupation.label')),
          hintText: AppLocalizations.t(context, 'profileOccupation.hint'),
          menuHeight: 320,
          initialSelection: _selection,
          enableFilter: true,
          requestFocusOnTap: true,
          expandedInsets: EdgeInsets.zero,
          dropdownMenuEntries: [
            for (final career in _careers.entries)
              DropdownMenuEntry(
                value: career.key,
                label: AppLocalizations.t(context, career.value),
              ),
          ],
          onSelected: (career) => setState(() {
            _selection = career;
            widget.occupationController.text = career == 'Other'
                ? ''
                : career ?? '';
          }),
        ),
        if (_selection == 'Other')
          SoftInput(
            controller: widget.occupationController,
            label: AppLocalizations.t(context, 'profileOccupation.specify'),
            hint: AppLocalizations.t(context, 'profileOccupation.role'),
            inputFormatters: [LengthLimitingTextInputFormatter(100)],
          ),
        if (_selection != null)
          TextButton(
            onPressed: () => setState(() {
              _selection = null;
              widget.occupationController.clear();
            }),
            child: Text(AppLocalizations.t(context, 'profileOccupation.clear')),
          ),
        const SizedBox(height: AppSpacing.sm),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          title: Text(
            AppLocalizations.t(context, 'profileOccupation.support'),
            style: Theme.of(context).textTheme.labelLarge,
          ),
          subtitle: Text(AppLocalizations.t(context, 'profileOccupation.soon')),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppLocalizations.t(context, 'profileOccupation.info')),
          ],
        ),
      ],
    );
  }
}
