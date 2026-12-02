import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:my_wellness/common/helpers/app_router.gr.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/app_primary_button.dart';
import 'package:my_wellness/common/widgets/appbar/custom_app_bar.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_answer.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_definition.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_question.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_session.dart';
import 'package:my_wellness/features/assessments/presentation/bloc/assessments_bloc.dart';
import 'package:my_wellness/features/assessments/presentation/pages/assessment_terminated_screen.dart';
import 'package:my_wellness/features/assessments/presentation/widgets/assessment_bmi_step.dart';
import 'package:my_wellness/features/assessments/presentation/widgets/assessment_intro_skeleton.dart';
import 'package:my_wellness/features/assessments/presentation/widgets/assessment_progress_bar.dart';
import 'package:my_wellness/features/assessments/presentation/widgets/assessment_question_view.dart';
import 'package:my_wellness/features/assessments/presentation/widgets/assessment_session_bottom_bar.dart';
import 'package:my_wellness/features/assessments/presentation/widgets/assessment_toast_listener.dart';
import 'package:my_wellness/features/account/presentation/bloc/account_bloc.dart';

@RoutePage()
class AssessmentSessionScreen extends StatelessWidget {
  final String slug;

  const AssessmentSessionScreen({super.key, required this.slug});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: context.read<AssessmentsBloc>(),
      child: AssessmentToastListener(child: _AssessmentSessionBody(slug: slug)),
    );
  }
}

class _AssessmentSessionBody extends StatefulWidget {
  final String slug;

  const _AssessmentSessionBody({required this.slug});

  @override
  State<_AssessmentSessionBody> createState() => _AssessmentSessionBodyState();
}

class _AssessmentSessionBodyState extends State<_AssessmentSessionBody> {
  String? _pendingAnswer;
  bool? _priorCancerHistory;
  String? _priorCancerType;
  final TextEditingController _priorCancerYear = TextEditingController();
  int _lastIndex = -1;
  int? _reviewIndex;
  List<AssessmentAnswer>? _lastSavedAnswers;
  bool _navigated = false;

  @override
  void dispose() {
    _priorCancerYear.dispose();
    super.dispose();
  }

  void _scheduleCompleteRedirect() {
    if (_navigated) return;
    _navigated = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.router.replace(AssessmentCompleteRoute(slug: widget.slug));
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AssessmentsBloc>().state;
    final session = state.session;
    final def = state.definition;

    if (state.terminated) {
      return AssessmentTerminatedRouteView(
        reference: state.terminationReference,
      );
    }

    if (state.status == AssessmentStatus.error) {
      return _AssessmentPageScaffold(
        title: AppLocalizations.getString(context, 'assessment.title'),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  state.errorMessage ??
                      AppLocalizations.getString(
                        context,
                        'assessment.loadFailed',
                      ),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                AppPrimaryButton(
                  onPressed: () => context.router.maybePop(),
                  label: AppLocalizations.getString(context, 'common.back'),
                  height: 48,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.status == AssessmentStatus.completed) {
      _scheduleCompleteRedirect();
      return const Scaffold(body: SafeArea(child: AssessmentIntroSkeleton()));
    }

    if (session == null || def == null) {
      return const Scaffold(body: SafeArea(child: AssessmentIntroSkeleton()));
    }

    if (session.status != AssessmentSessionStatus.inProgress) {
      if (session.status == AssessmentSessionStatus.needsPreScreening) {
        final submitting = state.status == AssessmentStatus.submitting;
        final hasHistory = _priorCancerHistory;
        final year = int.tryParse(_priorCancerYear.text.trim());
        final valid =
            hasHistory != null &&
            (hasHistory == false || _priorCancerType != null) &&
            (_priorCancerYear.text.trim().isEmpty || year != null);
        return _AssessmentPageScaffold(
          title: def.shortTitle,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                AppLocalizations.getString(
                  context,
                  'assessment.priorCancerQuestion',
                ),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              RadioGroup<bool>(
                groupValue: _priorCancerHistory,
                onChanged: (value) => setState(() {
                  _priorCancerHistory = value;
                  if (value == false) {
                    _priorCancerType = null;
                    _priorCancerYear.clear();
                  }
                }),
                child: Column(
                  children: [
                    RadioListTile<bool>(
                      value: true,
                      enabled: !submitting,
                      title: Text(AppLocalizations.t(context, 'common.yes')),
                    ),
                    RadioListTile<bool>(
                      value: false,
                      enabled: !submitting,
                      title: Text(AppLocalizations.t(context, 'common.no')),
                    ),
                  ],
                ),
              ),
              if (hasHistory == true) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _priorCancerType,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.getString(
                      context,
                      'assessment.cancerType',
                    ),
                    border: OutlineInputBorder(),
                  ),
                  items:
                      const [
                            'breast',
                            'cervical',
                            'prostate',
                            'esophageal',
                            'colorectal',
                            'other',
                          ]
                          .map(
                            (type) => DropdownMenuItem(
                              value: type,
                              child: Text(
                                AppLocalizations.getString(
                                  context,
                                  switch (type) {
                                    'breast' => 'assessment.cancerBreast',
                                    'cervical' => 'assessment.cancerCervical',
                                    'prostate' => 'assessment.cancerProstate',
                                    'esophageal' =>
                                      'assessment.cancerOesophageal',
                                    'colorectal' =>
                                      'assessment.cancerColorectal',
                                    _ => 'assessment.cancerOther',
                                  },
                                ),
                              ),
                            ),
                          )
                          .toList(),
                  onChanged: submitting
                      ? null
                      : (value) => setState(() => _priorCancerType = value),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _priorCancerYear,
                  enabled: !submitting,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.getString(
                      context,
                      'assessment.yearDiagnosedOptional',
                    ),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              AppPrimaryButton(
                onPressed: !valid || submitting
                    ? null
                    : () => context.read<AssessmentsBloc>().add(
                        SubmitCancerPreScreeningEvent(
                          priorCancerHistory: hasHistory ? 'yes' : 'no',
                          priorCancerType: hasHistory ? _priorCancerType! : '',
                          priorCancerYear: hasHistory ? year : null,
                        ),
                      ),
                label: submitting
                    ? AppLocalizations.getString(
                        context,
                        'assessment.submitting',
                      )
                    : AppLocalizations.getString(context, 'common.continue'),
                height: 52,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: submitting ? null : () => context.router.maybePop(),
                child: Text(AppLocalizations.getString(context, 'common.back')),
              ),
            ],
          ),
        );
      }
      final message = switch (session.status) {
        AssessmentSessionStatus.awaitingPayment => AppLocalizations.getString(
          context,
          'assessment.awaitingPayment',
        ),
        AssessmentSessionStatus.awaitingCall => AppLocalizations.getString(
          context,
          'assessment.awaitingCall',
        ),
        _ => AppLocalizations.getString(context, 'assessment.notReady'),
      };
      return _AssessmentPageScaffold(
        title: def.shortTitle,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                AppPrimaryButton(
                  onPressed: () => context.router.maybePop(),
                  label: AppLocalizations.getString(context, 'common.back'),
                  height: 48,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!identical(state.answers, _lastSavedAnswers)) {
      _lastSavedAnswers = state.answers;
      _reviewIndex = null;
      _lastIndex = -1;
    }
    final index = _reviewIndex ?? session.currentIndex;
    final q = def.questionByIndex(index);
    if (q == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final bloc = context.read<AssessmentsBloc>();
        if (!bloc.state.completionHandled) {
          bloc.add(const FetchScoreEvent());
        }
      });
      return const Scaffold(body: SafeArea(child: AssessmentIntroSkeleton()));
    }

    if (index != _lastIndex) {
      _lastIndex = index;
      _pendingAnswer = state.answers
          .where((answer) => answer.questionKey == q.key)
          .firstOrNull
          ?.answer;
    }

    final isBmi = q.type == AssessmentQuestionType.bmi;
    final isSubmitting = state.status == AssessmentStatus.submitting;
    final canProceed = q.isValidAnswer(_pendingAnswer);
    final profile = context.watch<AccountBloc>().state.profile;

    return BlocListener<AssessmentsBloc, AssessmentsState>(
      listenWhen: (previous, current) {
        final previousQuestion = previous.definition?.questionByIndex(
          previous.session?.currentIndex ?? -1,
        );
        return previous.status == AssessmentStatus.submitting &&
            (current.status == AssessmentStatus.ready ||
                current.status == AssessmentStatus.completed) &&
            previousQuestion?.type == AssessmentQuestionType.bmi;
      },
      listener: (context, state) {
        context.read<AccountBloc>().add(const FetchProfileEvent());
      },
      child: Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (_, _) => [
            CustomAppBar(title: def.shortTitle, isHome: false),
          ],
          body: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
                  child: AssessmentProgressBar(
                    current: index,
                    total: session.totalQuestions,
                    section: q.section,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                sliver: SliverToBoxAdapter(
                  child: isBmi
                      ? AssessmentBmiStep(
                          initialWeightKg:
                              state.answers
                                  .where(
                                    (answer) =>
                                        answer.questionKey == 'weight_kg',
                                  )
                                  .firstOrNull
                                  ?.answer ??
                              profile?.weightKg?.toString(),
                          initialHeightCm:
                              state.answers
                                  .where(
                                    (answer) =>
                                        answer.questionKey == 'height_cm',
                                  )
                                  .firstOrNull
                                  ?.answer ??
                              profile?.heightCm?.toString(),
                          submitting: isSubmitting,
                        )
                      : AssessmentQuestionView(
                          key: ValueKey(q.key),
                          question: q,
                          initialValue: _pendingAnswer,
                          onChanged: (v) => setState(() => _pendingAnswer = v),
                        ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: isBmi
            ? null
            : AssessmentSessionBottomBar(
                canProceed: canProceed,
                submitting: isSubmitting,
                onBack: () => _reviewPrevious(def, state.answers, index),
                onNext: _submitAnswer,
              ),
      ),
    );
  }

  void _reviewPrevious(
    AssessmentDefinition definition,
    List<AssessmentAnswer> answers,
    int index,
  ) {
    final category = definition.category.trim().toLowerCase();
    final firstEditable = category == 'cancer' || category == 'metabolic'
        ? 2
        : 0;
    final answeredKeys = answers.map((answer) => answer.questionKey).toSet();
    for (var previous = index - 1; previous >= firstEditable; previous--) {
      final question = definition.questionByIndex(previous);
      if (question != null &&
          question.type != AssessmentQuestionType.bmi &&
          answeredKeys.contains(question.key)) {
        setState(() => _reviewIndex = previous);
        return;
      }
    }
    context.router.maybePop();
  }

  void _submitAnswer() {
    final state = context.read<AssessmentsBloc>().state;
    final session = state.session;
    final def = state.definition;
    if (session == null || def == null) return;

    final q = def.questionByIndex(_reviewIndex ?? session.currentIndex);
    if (q == null || !q.isValidAnswer(_pendingAnswer)) return;

    context.read<AssessmentsBloc>().add(
      SubmitAnswerEvent(
        questionKey: q.key,
        questionIndex: q.index,
        answer: _pendingAnswer ?? '',
      ),
    );
  }
}

class _AssessmentPageScaffold extends StatelessWidget {
  const _AssessmentPageScaffold({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: NestedScrollView(
      headerSliverBuilder: (_, _) => [
        CustomAppBar(title: title, isHome: false),
      ],
      body: SafeArea(top: false, child: child),
    ),
  );
}
