import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_wellness/common/res/app_spacing.dart';
import 'package:my_wellness/common/res/colors.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/features/vitals/domain/entities/vitals_access.dart';

class VitalsNavigatorCallCard extends StatelessWidget {
  final VitalsAccess access;
  final VoidCallback onAlert;

  const VitalsNavigatorCallCard({
    super.key,
    required this.access,
    required this.onAlert,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final alerted = access.navigatorAlerted;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: AppRadius.lgAll,
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    alerted
                        ? Icons.check_circle_outline_rounded
                        : Icons.support_agent_rounded,
                    size: 30,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  AppLocalizations.t(context, 'assessment.paymentReceived'),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  alerted
                      ? AppLocalizations.getString(
                          context,
                          'vitals.navigatorRequestReceived',
                        )
                      : AppLocalizations.getString(
                          context,
                          'vitals.navigatorRestrictedBody',
                        ),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 13.5,
                    height: 1.5,
                    color: cs.onSurface.withValues(alpha: 0.65),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                if (alerted)
                  Text(
                    AppLocalizations.t(context, 'vitals.navigatorNoAction'),
                    textAlign: TextAlign.center,
                  )
                else
                  FilledButton.icon(
                    onPressed: onAlert,
                    icon: Icon(Icons.phone_in_talk_outlined, size: 18),
                    label: Text(
                      AppLocalizations.getString(
                        context,
                        'vitals.navigatorRequestCall',
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryColor,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.mdAll,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
