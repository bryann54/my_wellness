import 'package:my_wellness/common/res/localized_failure.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_wellness/common/notifiers/locale_provider.dart';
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
    if (tab != null) {
      final section = AccountSettingsSection.values.firstWhere(
        (section) => section.pathValue == tab,
        orElse: () => AccountSettingsSection.profile,
      );
      return AccountSettingsSectionScreen(
        key: ValueKey(section),
        section: section,
      );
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
          const AccountSectionDivider(),
          MenuItemTile(
            icon: Icons.language_outlined,
            title: AppLocalizations.t(context, 'settings.language'),
            subtitle: AppLocalizations.t(context, 'settings.languageSub'),
            onTap: () => _pickLanguage(context),
          ),
        ],
      ),
    );
  }

  Future<void> _pickLanguage(BuildContext context) async {
    final provider = context.read<LocaleProvider>();
    final current = provider.locale.languageCode;
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppLocalizations.t(sheetContext, 'settings.language'),
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
            for (final (code, key) in [
              ('en', 'language.english'),
              ('sw', 'language.swahili'),
            ])
              ListTile(
                title: Text(AppLocalizations.t(sheetContext, key)),
                selected: code == current,
                trailing: code == current ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(sheetContext, code),
              ),
          ],
        ),
      ),
    );
    if (!context.mounted || picked == null || picked == current) return;
    provider.setLocale(Locale(picked));
    context.read<AccountBloc>().add(ChangeLanguageEvent(langCode: picked));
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
              AccountSettingsSection.security => AccountActionSection.security,
              AccountSettingsSection.privacy => AccountActionSection.privacy,
              _ => AccountActionSection.danger,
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
        AppSnackbar.success(
          context,
          AppLocalizations.t(context, 'profile.detailsUpdated'),
        );
      } else if (state.settingsStatus == AccountStatus.error &&
          state.settingsFailure != null) {
        AppSnackbar.error(
          context,
          localizedFailure(context, state.settingsFailure!),
        );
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
                title: AppLocalizations.t(context, 'profile.progressTitle'),
                subtitle: AppLocalizations.t(context, 'profile.progressValue', {
                  'filled': '${progress.filled}',
                  'total': '${progress.total}',
                  'percent': '${progress.percent}',
                }),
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
