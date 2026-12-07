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
  static const _careers = [
    'Teacher',
    'Nurse',
    'Doctor',
    'Clinical Officer',
    'Pharmacist',
    'Farmer',
    'Driver',
    'Boda Boda Rider',
    'Shopkeeper / Trader',
    'Accountant',
    'Engineer',
    'Software Developer / IT',
    'Police Officer',
    'Civil Servant',
    'Mechanic',
    'Electrician',
    'Tailor',
    'Hairdresser / Barber',
    'Construction Worker',
    'Security Guard',
    'Sales / Marketing',
    'Domestic Worker',
    'Lawyer',
    'Banker',
    'Social Worker',
    'Journalist / Media',
    'Artisan / Fundi',
    'Casual Laborer',
    'Entrepreneur / Business Owner',
    'Other',
  ];

  late String? _selection = widget.profile.occupation.isEmpty
      ? null
      : _careers.contains(widget.profile.occupation)
      ? widget.profile.occupation
      : 'Other';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownMenu<String>(
          key: ValueKey(_selection),
          label: const Text('Occupation'),
          hintText: 'Select your occupation or current role',
          menuHeight: 320,
          initialSelection: _selection,
          enableFilter: true,
          requestFocusOnTap: true,
          expandedInsets: EdgeInsets.zero,
          dropdownMenuEntries: [
            for (final career in _careers)
              DropdownMenuEntry(value: career, label: career),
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
            label: 'Please specify (optional)',
            hint: 'Your role',
            inputFormatters: [LengthLimitingTextInputFormatter(100)],
          ),
        if (_selection != null)
          TextButton(
            onPressed: () => setState(() {
              _selection = null;
              widget.occupationController.clear();
            }),
            child: const Text('Clear occupation'),
          ),
        const SizedBox(height: AppSpacing.sm),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          title: Text(
            'Occupation-informed support',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          subtitle: const Text('Coming soon'),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'A future update may use this choice to offer relevant optional questions and guidance about work or daily-life stressors. Your occupation will not change the validated PHQ-9, GAD-7 or PSS-4 scoring.',
            ),
          ],
        ),
      ],
    );
  }
}
