import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_wellness/common/helpers/app_router.gr.dart';
import 'package:my_wellness/common/res/app_spacing.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/app_primary_button.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_session.dart';
import 'package:my_wellness/features/assessments/presentation/bloc/assessments_bloc.dart';
import 'package:my_wellness/features/assessments/presentation/pages/assessment_terminated_screen.dart';
import 'package:my_wellness/features/assessments/presentation/widgets/assessment_toast_listener.dart';
import 'package:my_wellness/features/assessments/presentation/widgets/cancer/cancer_pre_screening_gate.dart';
import 'package:my_wellness/features/assessments/presentation/widgets/intro/before_you_begin.dart';
import 'package:my_wellness/features/assessments/presentation/widgets/intro/encouraging_fact_screen.dart';
import 'package:my_wellness/features/assessments/presentation/widgets/intro/plain_intro_card.dart';
import 'package:my_wellness/features/assessments/presentation/widgets/assessment_intro_skeleton.dart';

@RoutePage()
class AssessmentIntroScreen extends StatelessWidget {
  final String slug;
  final String? sessionId;
  final bool retake;

  const AssessmentIntroScreen({
    super.key,
    required this.slug,
    this.sessionId,
    this.retake = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: context.read<AssessmentsBloc>(),
      child: AssessmentToastListener(
        child: _AssessmentIntroBody(
          key: ValueKey((slug, sessionId, retake)),
          slug: slug,
          sessionId: sessionId,
          retake: retake,
        ),
      ),
    );
  }
}

class _AssessmentIntroBody extends StatefulWidget {
  final String slug;
  final String? sessionId;
  final bool retake;

  const _AssessmentIntroBody({
    super.key,
    required this.slug,
    required this.sessionId,
    required this.retake,
  });

  @override
  State<_AssessmentIntroBody> createState() => _AssessmentIntroBodyState();
}

class _AssessmentIntroBodyState extends State<_AssessmentIntroBody> {
  bool _redirectScheduled = false;
  bool _requested = false;
  Timer? _paymentPoll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bloc = context.read<AssessmentsBloc>();
      setState(() => _requested = true);
      if (widget.sessionId != null) {
        bloc.add(
          ResumeAssessmentsEvent(
            slug: widget.slug,
            sessionId: widget.sessionId!,
          ),
        );
      } else {
        bloc.add(StartAssessmentsEvent(widget.slug, retake: widget.retake));
      }
      _paymentPoll = Timer.periodic(const Duration(seconds: 5), (_) {
        if (!bloc.isClosed &&
            bloc.state.session?.assessmentSlug == widget.slug &&
            bloc.state.session?.status ==
                AssessmentSessionStatus.awaitingPayment) {
          bloc.add(RefreshAssessmentPaymentEvent(widget.slug));
        }
      });
    });
  }

  @override
  void dispose() {
    _paymentPoll?.cancel();
    super.dispose();
  }

  void _scheduleRedirect(PageRouteInfo route) {
    if (_redirectScheduled || ModalRoute.isCurrentOf(context) == false) return;
    _redirectScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ModalRoute.isCurrentOf(context) == false) {
        _redirectScheduled = false;
        return;
      }
      context.router.replace(route);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AssessmentsBloc>().state;
    final def = state.definition;

    if (!_requested ||
        state.status == AssessmentStatus.loading ||
        state.status == AssessmentStatus.initial) {
      return _loading;
    }

    // Completed session — skip the intro entirely.
    if (state.session?.status == AssessmentSessionStatus.completed ||
        state.status == AssessmentStatus.completed) {
      _scheduleRedirect(AssessmentCompleteRoute(slug: widget.slug));
      return _loading;
    }

    if (state.status == AssessmentStatus.error) {
      final blockingSlug = state.blockingSlug;
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (blockingSlug != null) ...[
                      Text(
                        AppLocalizations.t(
                          context,
                          'assessment.otherAssessmentTitle',
                        ),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    Text(
                      state.errorMessage ??
                          AppLocalizations.getString(
                            context,
                            'assessment.loadFailed',
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (blockingSlug != null) ...[
                      AppPrimaryButton(
                        onPressed: () => context.router.replace(
                          AssessmentIntroRoute(slug: blockingSlug),
                        ),
                        label: AppLocalizations.t(
                          context,
                          'assessment.resumeOther',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                    TextButton(
                      onPressed: () => context.router.maybePop(),
                      child: Text(
                        AppLocalizations.t(
                          context,
                          'assessment.backToAssessments',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (def == null) {
      return _loading;
    }

    if (state.terminated) {
      return AssessmentTerminatedRouteView(
        reference: state.terminationReference,
      );
    }

    final session = state.session;

    // 1. Pre-screening gate.
    if (session != null &&
        session.status == AssessmentSessionStatus.needsPreScreening) {
      return CancerPreScreeningGate(
        slug: widget.slug,
        shortTitle: def.shortTitle,
        tagline: def.tagline,
      );
    }

    final showPlainIntro =
        state.canStart?.isChapterLocked == true ||
        (session != null &&
            (session.status == AssessmentSessionStatus.awaitingPayment ||
                session.status == AssessmentSessionStatus.awaitingCall));

    if (showPlainIntro) {
      return PlainIntroCard(
        slug: widget.slug,
        session: session,
        definition: def,
        canStart: state.canStart,
      );
    }

    if (def.beforeYouBegin.isNotEmpty) {
      return BeforeYouBeginPages(
        slug: widget.slug,
        pages: def.beforeYouBegin,
        shortTitle: def.shortTitle,
        onCompleted: () => _goToQuestions(context),
      );
    }

    if (def.encouragingFact != null && def.isCancer) {
      return EncouragingFactScreen(
        slug: widget.slug,
        fact: def.encouragingFact!,
        shortTitle: def.shortTitle,
        onContinue: () => _goToQuestions(context),
      );
    }

    // 6. Session ready to answer — straight to the questions.
    if (session?.status == AssessmentSessionStatus.inProgress) {
      _scheduleRedirect(AssessmentSessionRoute(slug: widget.slug));
      return _loading;
    }

    // Fallback — nothing to render.
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppLocalizations.getString(context, 'assessment.loadFailed'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              AppPrimaryButton(
                onPressed: () => context.router.maybePop(),
                label: AppLocalizations.getString(context, 'common.back'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _goToQuestions(BuildContext context) {
    context.router.replace(AssessmentSessionRoute(slug: widget.slug));
  }

  static const _loading = Scaffold(
    body: SafeArea(child: AssessmentIntroSkeleton()),
  );
}
