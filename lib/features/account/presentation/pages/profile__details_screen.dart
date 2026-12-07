import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:my_wellness/features/account/domain/entities/health_profile.dart';
import 'package:my_wellness/features/account/presentation/pages/settings_screen.dart';

@RoutePage()
class ProfileDetailsScreen extends StatelessWidget {
  const ProfileDetailsScreen({super.key, required this.profile});

  final HealthProfile profile;

  @override
  Widget build(BuildContext context) => const AccountSettingsSectionScreen(
    section: AccountSettingsSection.profile,
  );
}
