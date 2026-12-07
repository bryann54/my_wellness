import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_wellness/common/res/app_spacing.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/account_section_card.dart';
import 'package:my_wellness/common/widgets/app_snackbar.dart';
import 'package:my_wellness/common/widgets/appbar/custom_app_bar.dart';
import 'package:my_wellness/features/account/presentation/bloc/account_bloc.dart';
import 'package:my_wellness/features/account/presentation/widgets/account_settings_actions.dart';
import 'package:my_wellness/features/account/presentation/widgets/menu_item_tile.dart';
import 'package:my_wellness/features/account/presentation/widgets/next_of_kin_panel.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/editable_details_section.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/profile_details_shimmer.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/profile_section_card.dart';
import 'package:my_wellness/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:my_wellness/features/notifications/presentation/widgets/notification_permission_sheet.dart';

enum AccountSettingsSection {
  profile('general', 'profile.detailsTitle', Icons.person_outline_rounded),
  security('security', 'settings.security', Icons.lock_outline_rounded),
  notifications(
    'notifications',
    'settings.notifications',
    Icons.notifications_none_rounded,
  ),
  nextOfKin('next-of-kin', 'settings.nextOfKin', Icons.people_outline_rounded),
  privacy('privacy', 'settings.privacyAndData', Icons.shield_outlined),
  danger('danger', 'settings.dangerZone', Icons.warning_amber_rounded);

  const AccountSettingsSection(this.pathValue, this.label, this.icon);

  final String pathValue;
  final String label;
  final IconData icon;

  String get location => '/account?tab=$pathValue';
}

@RoutePage()
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tab = context.routeData.queryParams.optString('tab');
    for (final section in AccountSettingsSection.values) {
      if (section.pathValue == tab) {
        return AccountSettingsSectionScreen(
          key: ValueKey(section),
          section: section,
        );
      }
    }
    final sections = AccountSettingsSection.values.where(
      (section) => section != AccountSettingsSection.profile,
    );
    return _AccountPage(
      title: AppLocalizations.t(context, 'settings.accountTitle'),
      child: AccountSectionCard(
        margin: EdgeInsets.zero,
        children: [
          for (final (index, section) in sections.indexed) ...[
            if (index > 0) const AccountSectionDivider(),
            MenuItemTile(
              icon: section.icon,
              title: AppLocalizations.t(context, section.label),
              onTap: () => context.router.root.pushPath(section.location),
            ),
          ],
        ],
      ),
    );
  }
}

class AccountSettingsSectionScreen extends StatefulWidget {
  const AccountSettingsSectionScreen({super.key, required this.section});

  final AccountSettingsSection section;

  @override
  State<AccountSettingsSectionScreen> createState() =>
      _AccountSettingsSectionScreenState();
}

class _AccountSettingsSectionScreenState
    extends State<AccountSettingsSectionScreen> {
  @override
  void initState() {
    super.initState();
    switch (widget.section) {
      case AccountSettingsSection.profile:
      case AccountSettingsSection.privacy:
        context.read<AccountBloc>().add(
          const FetchProfileEvent(raw: true, force: false),
        );
      case AccountSettingsSection.notifications:
        context.read<NotificationsBloc>()
          ..add(const RefreshPermissionEvent())
          ..add(const LoadNotificationPreferencesEvent());
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final section = widget.section;
    return BlocProvider.value(
      value: context.read<AccountBloc>(),
      child: _AccountPage(
        title: AppLocalizations.t(context, section.label),
        child: switch (section) {
          AccountSettingsSection.profile => const _ProfileDetails(),
          AccountSettingsSection.notifications =>
            const NotificationPermissionSheet(embedded: true),
          AccountSettingsSection.nextOfKin => const NextOfKinPanel(),
          _ => AccountSettingsActions(
            section: switch (section) {
              AccountSettingsSection.security => 'Security',
              AccountSettingsSection.privacy => 'Privacy & your data',
              _ => 'Danger zone',
            },
            onReviewSessions: () => context.router.root.pushPath(
              AccountSettingsSection.danger.location,
            ),
          ),
        },
      ),
    );
  }
}

class _AccountPage extends StatelessWidget {
  const _AccountPage({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: CustomScrollView(
      slivers: [
        CustomAppBar(title: title),
        SliverSafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          sliver: SliverToBoxAdapter(child: child),
        ),
      ],
    ),
  );
}

class _ProfileDetails extends StatelessWidget {
  const _ProfileDetails();

  @override
  Widget build(BuildContext context) => BlocConsumer<AccountBloc, AccountState>(
    listenWhen: (previous, current) =>
        previous.settingsStatus != current.settingsStatus,
    listener: (context, state) {
      if (ModalRoute.of(context)?.isCurrent == false) return;
      if (state.settingsStatus == AccountStatus.updated) {
        AppSnackbar.success(context, 'Account details updated');
      } else if (state.settingsStatus == AccountStatus.error &&
          state.settingsError != null) {
        AppSnackbar.error(context, state.settingsError!);
      }
    },
    builder: (context, state) {
      final profile = state.settingsProfile;
      if (profile != null) {
        final progress = profile.progress;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (MediaQuery.sizeOf(context).width >= 760 &&
                progress != null) ...[
              ProfileSectionCard(
                icon: Icons.person_outline_rounded,
                title: 'Your profile progress',
                subtitle:
                    '${progress.filled} of ${progress.total} fields · ${progress.percent}%',
                children: [
                  LinearProgressIndicator(
                    value: progress.percent.clamp(0, 100) / 100,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            EditableDetailsSection(profile: profile),
          ],
        );
      }
      if (state.settingsStatus == AccountStatus.error) {
        return TextButton(
          onPressed: () => context.read<AccountBloc>().add(
            const FetchProfileEvent(raw: true),
          ),
          child: Text(AppLocalizations.t(context, 'common.retry')),
        );
      }
      return const ProfileDetailsShimmer();
    },
  );
}
