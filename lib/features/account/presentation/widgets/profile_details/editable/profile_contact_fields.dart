import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_wellness/common/res/app_spacing.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/soft_input.dart';
import 'package:my_wellness/common/widgets/app_snackbar.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/features/account/data/datasources/account_remote_datasource.dart';
import 'package:my_wellness/features/account/domain/entities/health_profile.dart';
import 'package:my_wellness/features/account/presentation/bloc/account_bloc.dart';
import 'package:my_wellness/features/account/presentation/widgets/account_settings_actions.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/profile_read_only_row.dart';

class ProfileContactFields extends StatefulWidget {
  final HealthProfile profile;
  final TextEditingController phoneController;
  final TextEditingController emailController;

  const ProfileContactFields({
    super.key,
    required this.profile,
    required this.phoneController,
    required this.emailController,
  });

  @override
  State<ProfileContactFields> createState() => _ProfileContactFieldsState();
}

class _ProfileContactFieldsState extends State<ProfileContactFields> {
  bool _verifying = false;

  Future<void> _verify(String channel) async {
    final remote = getIt<AccountRemoteDataSource>();
    setState(() => _verifying = true);
    try {
      await remote.requestContactVerification(channel);
      if (!mounted) return;
      AppSnackbar.success(
        context,
        AppLocalizations.t(context, 'profileContact.sent'),
      );
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => AccountInputDialog(
          title: AppLocalizations.t(
            context,
            channel == 'email'
                ? 'profileContact.verifyEmail'
                : 'profileContact.verifyPhone',
          ),
          description: AppLocalizations.t(context, 'profileContact.codePrompt'),
          fields: [AppLocalizations.t(context, 'profileContact.code')],
          actionLabel: AppLocalizations.t(context, 'profileContact.confirm'),
          busyLabel: AppLocalizations.t(context, 'profileContact.verifying'),
          codeOnly: true,
          enabled: (values) => values.single.length == 6,
          submit: (values) =>
              remote.confirmContactVerification(channel, values.single),
        ),
      );
      if (!mounted || confirmed != true) return;
      AppSnackbar.success(
        context,
        channel == 'email'
            ? AppLocalizations.t(context, 'profileContact.emailVerified')
            : AppLocalizations.t(context, 'profileContact.phoneVerified'),
      );
      context.read<AccountBloc>().add(const FetchProfileEvent(raw: true));
    } catch (error) {
      if (mounted) {
        AppSnackbar.error(
          context,
          accountActionError(
            error,
            AppLocalizations.t(context, 'profileContact.sendError'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Widget _verificationRow(String channel, String destination, bool verified) {
    final email = channel == 'email';
    final theme = Theme.of(context);
    final profile = widget.profile;
    final differsFromContact = !email && destination != profile.phone.trim();
    final status = AppLocalizations.t(
      context,
      verified ? 'profileContact.verified' : 'profileContact.unverified',
    );
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(
        verified
            ? Icons.check_circle_outline_rounded
            : Icons.info_outline_rounded,
        color: theme.colorScheme.primary,
        size: 20,
      ),
      title: Text(
        email
            ? AppLocalizations.t(context, 'profileContact.emailVerification')
            : AppLocalizations.t(context, 'profileContact.phoneVerification'),
        style: theme.textTheme.labelLarge,
      ),
      subtitle: Text(
        destination.isEmpty
            ? email
                  ? AppLocalizations.t(context, 'profileContact.emailEmpty')
                  : AppLocalizations.t(context, 'profileContact.phoneEmpty')
            : '${differsFromContact ? '$destination · ' : ''}$status',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: widget.profile.pendingContactVerifications.contains(channel)
          ? TextButton(
              onPressed: _verifying ? null : () => _verify(channel),
              child: Text(AppLocalizations.t(context, 'profileContact.verify')),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (profile.email.isEmpty)
          SoftInput(
            controller: widget.emailController,
            label: AppLocalizations.t(context, 'profileContact.emailAddress'),
            hint: AppLocalizations.t(context, 'profileContact.emailHint'),
            keyboardType: TextInputType.emailAddress,
          )
        else
          ProfileReadOnlyRow(
            label: AppLocalizations.t(context, 'profileContact.emailAddress'),
            value: profile.email,
          ),
        const SizedBox(height: 12),
        SoftInput(
          controller: widget.phoneController,
          label: AppLocalizations.getString(context, 'profile.phone'),
          hint: AppLocalizations.getString(context, 'profile.phoneExample'),
          keyboardType: TextInputType.phone,
          inputFormatters: [LengthLimitingTextInputFormatter(20)],
        ),
        if (profile.email.isEmpty)
          Text(AppLocalizations.t(context, 'profileContact.emailNote')),
        const SizedBox(height: AppSpacing.sm),
        const Divider(height: 1),
        _verificationRow('email', profile.email, profile.emailVerified),
        const Divider(height: 1),
        _verificationRow('phone', profile.accountPhone, profile.phoneVerified),
        if (profile.pendingContactVerifications.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppLocalizations.t(context, 'profileContact.secureNote'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
