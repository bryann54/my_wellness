import 'package:flutter/material.dart';
import 'package:my_wellness/common/res/app_spacing.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/shimmer.dart';

class ProfileDetailsShimmer extends StatelessWidget {
  const ProfileDetailsShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final skeleton = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _section(colors, fields: 2),
        const SizedBox(height: AppSpacing.md),
        _section(colors, fields: 3),
      ],
    );
    return Semantics(
      label: AppLocalizations.t(context, 'common.loading'),
      liveRegion: true,
      child: MediaQuery.disableAnimationsOf(context)
          ? skeleton
          : Shimmer(child: skeleton),
    );
  }

  Widget _section(ColorScheme colors, {required int fields}) => DecoratedBox(
    decoration: BoxDecoration(
      color: colors.surface,
      border: Border.all(color: colors.outlineVariant.withValues(alpha: .5)),
      borderRadius: AppRadius.mdAll,
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _block(colors, height: 36, width: 36),
              const SizedBox(width: AppSpacing.sm),
              _block(colors, height: 16, width: 130),
            ],
          ),
          for (var field = 0; field < fields; field++) ...[
            const SizedBox(height: AppSpacing.md),
            _block(colors, height: 12, width: field.isEven ? 88 : 116),
            const SizedBox(height: AppSpacing.xs),
            _block(colors, height: 44, width: double.infinity),
          ],
        ],
      ),
    ),
  );

  Widget _block(
    ColorScheme colors, {
    required double height,
    required double width,
  }) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(8),
    ),
  );
}
