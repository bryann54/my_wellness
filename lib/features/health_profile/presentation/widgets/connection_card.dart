import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:my_wellness/common/helpers/app_router.gr.dart';
import 'package:my_wellness/common/res/app_spacing.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/app_primary_button.dart';
import 'package:my_wellness/common/widgets/app_snackbar.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/features/health_profile/domain/entities/dha_connection.dart';
import 'package:my_wellness/features/health_profile/presentation/bloc/dha_connection_cubit.dart';

class ConnectionCard extends StatefulWidget {
  const ConnectionCard({super.key, required this.onHistoryRefresh});

  final Future<void> Function() onHistoryRefresh;

  @override
  State<ConnectionCard> createState() => _ConnectionCardState();
}

class _ConnectionCardState extends State<ConnectionCard> {
  late final _cubit = getIt<DhaConnectionCubit>();
  late final StreamSubscription<({DhaConnectionEffect effect, String? message})>
  _effects;

  @override
  void initState() {
    super.initState();
    _effects = _cubit.effects.listen(_onEffect);
    unawaited(_cubit.checkStatus());
  }

  @override
  void dispose() {
    unawaited(_effects.cancel());
    unawaited(_cubit.close());
    super.dispose();
  }

  Future<void> _onEffect(
    ({DhaConnectionEffect effect, String? message}) event,
  ) async {
    if (!mounted) return;
    switch (event.effect) {
      case DhaConnectionEffect.refreshHistory:
        await widget.onHistoryRefresh();
      case DhaConnectionEffect.refreshRequested:
        AppSnackbar.success(
          context,
          _t(context, 'healthHistory.refreshRequested'),
        );
      case DhaConnectionEffect.openConsent:
        try {
          if (ModalRoute.of(context)?.isCurrent != false) {
            await context.router.push(const ShrConsentRoute());
          }
        } finally {
          if (mounted) await _cubit.consentClosed();
        }
      case DhaConnectionEffect.error:
        AppSnackbar.error(
          context,
          event.message ?? _t(context, 'healthHistory.dhaError'),
        );
      case DhaConnectionEffect.notice:
        AppSnackbar.info(context, event.message!);
      case DhaConnectionEffect.phoneMissing:
        AppSnackbar.info(
          context,
          _t(context, 'healthHistory.dhaPhoneMissingNotice'),
        );
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<DhaConnectionCubit, DhaConnectionView>(
        bloc: _cubit,
        builder: (context, state) {
          final status = state.status;
          if (status == null) return const SizedBox.shrink();

          final cs = Theme.of(context).colorScheme;
          final connected = status.hasOpenVisit;
          final nextEligible = status.canResync ? null : status.nextEligibleAt;
          final pending =
              !connected && status.request == DhaConsentRequest.pending;
          final sending = state.sending || pending;
          final message = status.message;
          final hasMessage = message != null && message.isNotEmpty;

          return Material(
            color: cs.surface,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.mdAll,
              side: BorderSide(color: cs.outlineVariant.withValues(alpha: .5)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Status row ─────────────────────────────────────────────
                  Row(
                    children: [
                      Icon(
                        Icons.folder_shared_outlined,
                        color: cs.primary,
                        size: 22,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          _t(context, 'healthHistory.connectionTitle'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _StatusChip(connected: connected),
                  const SizedBox(height: AppSpacing.sm),

                  // ── Fixed body paragraph (contract requirement) ────────────
                  Text(
                    _t(context, 'healthHistory.connectionBody'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),

                  if (status.recordsFetching) ...[
                    const SizedBox(height: 14),
                    const _FetchingBanner(),
                  ],

                  if (!connected && (status.phoneMissing || hasMessage)) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _InfoBanner(
                      icon: status.phoneMissing
                          ? Icons.phone_disabled_outlined
                          : Icons.info_outline,
                      text: hasMessage
                          ? message
                          : _t(context, 'healthHistory.dhaPhoneMissingInline'),
                    ),
                  ],

                  const SizedBox(height: 14),

                  // ── Connection status / cooldown line ──────────────────────
                  Text(
                    nextEligible != null
                        ? AppLocalizations.t(
                            context,
                            'healthHistory.cooldown',
                            {'date': _formatDateTime(context, nextEligible)},
                          )
                        : AppLocalizations.t(
                            context,
                            'healthHistory.connectionStatus',
                            {
                              'status': _t(
                                context,
                                connected
                                    ? 'healthHistory.active'
                                    : 'healthHistory.awaitingVerification',
                              ),
                            },
                          ),
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),

                  const SizedBox(height: 12),
                  AppPrimaryButton(
                    onPressed: sending
                        ? null
                        : status.canContinueConsent
                        ? _cubit.continueConsent
                        : status.canRequest
                        ? _cubit.start
                        : null,
                    label: _t(
                      context,
                      connected
                          ? (sending
                                ? 'healthHistory.refreshing'
                                : 'healthHistory.refreshFromDha')
                          : (sending
                                ? 'healthHistory.requesting'
                                : status.canContinueConsent
                                ? 'healthHistory.continueLinking'
                                : 'healthHistory.requestDhaConsent'),
                    ),
                    isLoading: sending,
                  ),
                ],
              ),
            ),
          );
        },
      );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.connected});
  final bool connected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: connected ? cs.secondaryContainer : cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _t(
          context,
          connected
              ? 'healthHistory.consentConfirmed'
              : 'healthHistory.consentNotConfirmed',
        ),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: connected ? cs.onSecondaryContainer : cs.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _FetchingBanner extends StatelessWidget {
  const _FetchingBanner();
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _t(context, 'healthHistory.fetchingRecords'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: cs.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

String _formatDateTime(BuildContext context, DateTime value) =>
    DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).add_Hm().format(value.toLocal());

String _t(BuildContext context, String key) =>
    AppLocalizations.getString(context, key);
