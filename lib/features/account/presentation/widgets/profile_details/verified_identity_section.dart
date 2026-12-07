import 'package:flutter/material.dart';

import 'package:my_wellness/common/res/app_spacing.dart';
import 'package:my_wellness/common/res/colors.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/app_primary_button.dart';
import 'package:my_wellness/features/account/domain/entities/health_profile.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/identity/update_identity_sheet.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/profile_read_only_row.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/profile_section_card.dart';

class VerifiedIdentitySection extends StatelessWidget {
  const VerifiedIdentitySection({
    super.key,
    required this.profile,
    this.issuingCountry,
    this.footer,
  });

  final HealthProfile profile;
  final String? issuingCountry;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final id = profile.nationalIdNumber ?? '';
    final verified = id.isNotEmpty;
    final masked = id.length <= 4
        ? '••••'
        : '${id.substring(0, 2)}••••${id.substring(id.length - 2)}';
    return ProfileSectionCard(
      icon: Icons.verified_user_outlined,
      title: 'Identity details',
      subtitle:
          "Your name, gender and date of birth come from your National ID, Maisha Card or passport.",
      children: [
        ProfileReadOnlyRow(
          label: AppLocalizations.getString(context, 'profile.fullName'),
          value: profile.fullName,
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ProfileReadOnlyRow(
                label: AppLocalizations.getString(context, 'auth.gender'),
                value: _genderLabel(context, profile.gender),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: ProfileReadOnlyRow(
                label: AppLocalizations.getString(context, 'auth.dateOfBirth'),
                value: profile.dateOfBirth ?? '—',
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ProfileReadOnlyRow(
          label: profile.nationalIdType == 'passport'
              ? 'Passport number (${issuingCountry ?? profile.nationalIdCountry})'
              : 'National ID / Maisha number',
          value: verified ? masked : 'Not provided',
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(verified ? 'Identity verified' : 'Identity not verified'),
        if (!verified)
          AppPrimaryButton(
            onPressed: () => UpdateIdentitySheet.show(context),
            label: AppLocalizations.getString(
              context,
              'profile.updateIdentity',
            ),
            borderRadius: AppRadius.md,
            color: AppColors.primaryColor,
          ),
        ?footer,
      ],
    );
  }

  static String _genderLabel(BuildContext context, String raw) {
    if (raw.isEmpty) return '—';
    final gender = raw.trim().toLowerCase();
    if (!const {'male', 'female', 'other'}.contains(gender)) return '—';
    final localized = AppLocalizations.getString(
      context,
      'profile.gender.$gender',
    );
    return localized.isEmpty ? '—' : localized;
  }
}
