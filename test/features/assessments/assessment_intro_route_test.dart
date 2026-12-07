import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_wellness/common/helpers/app_router.gr.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/core/errors/failures.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_answer.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_definition.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_session.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_question.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_option.dart';
import 'package:my_wellness/features/account/presentation/bloc/account_bloc.dart';
import 'package:my_wellness/features/assessments/domain/repositories/assessments_repository.dart';
import 'package:my_wellness/features/assessments/presentation/bloc/assessments_bloc.dart';
import 'package:my_wellness/features/assessments/presentation/pages/assessment_intro_screen.dart';
import 'package:my_wellness/features/assessments/presentation/widgets/assessment_intro_skeleton.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final blocked in [true, false]) {
    testWidgets(
      blocked
          ? 'replacing a blocked intro starts the blocking slug'
          : 'opening a new assessment keeps loading visible until questions open',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final start = blocked ? null : Completer<void>();
        final repository = _Assessments(start: start?.future);
        await tester.runAsync(() async {
          SharedPreferences.setMockInitialValues({});
          dotenv.loadFromString(envString: 'BASE_URL=https://example.test');
          await configureDependencies();
          await getIt.unregister<AssessmentsRepository>();
          getIt.registerSingleton<AssessmentsRepository>(repository);
          await AppLocalizations.preloadSupportedLocales();
        });
        addTearDown(getIt.reset);
        final bloc = getIt<AssessmentsBloc>();
        final router = RootStackRouter.build(
          routes: [
            AutoRoute(page: AssessmentIntroRoute.page, path: '/intro'),
            AutoRoute(
              page: PageInfo(
                'TestAssessmentList',
                builder: (_) => const Scaffold(),
              ),
              path: '/',
              initial: true,
            ),
            AutoRoute(page: AssessmentSessionRoute.page, path: '/session'),
            AutoRoute(
              page: PageInfo('TestOverlay', builder: (_) => const Scaffold()),
              path: '/overlay',
            ),
          ],
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: bloc),
              BlocProvider(create: (_) => getIt<AccountBloc>()),
            ],
            child: MaterialApp.router(
              routerConfig: router.config(),
              localizationsDelegates: const [AppLocalizations.delegate],
            ),
          ),
        );
        await tester.pumpAndSettle();
        unawaited(
          router.push<void>(
            AssessmentIntroRoute(slug: blocked ? 'phq9' : 'hypertension'),
          ),
        );
        if (blocked) {
          await tester.pumpAndSettle();
          expect(find.byType(AssessmentIntroScreen), findsOneWidget);
          expect(
            find.text('Finish your other assessment first'),
            findsOneWidget,
          );
          await tester.tap(find.text('Resume that assessment'));
        } else {
          for (var frame = 0; frame < 6; frame++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(tester.takeException(), isNull);
          expect(router.current.name, AssessmentIntroRoute.name);
          expect(find.byType(AssessmentIntroSkeleton), findsOneWidget);
          expect(find.bySemanticsLabel('Loading...'), findsOneWidget);

          unawaited(router.push<void>(const PageRouteInfo('TestOverlay')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          start!.complete();
          await tester.pump();
          await tester.pump();
          expect(
            find.byType(AssessmentIntroSkeleton, skipOffstage: false),
            findsOneWidget,
          );
          expect(router.current.name, 'TestOverlay');
          await router.maybePop();
        }
        await tester.pump();
        await tester.pumpAndSettle();
        expect(repository.started, [
          if (blocked) ('phq9', false),
          ('hypertension', false),
        ]);
        expect(repository.resumed, [
          ('hypertension', blocked ? 'existing-assessment' : 'new-assessment'),
        ]);
        expect(router.current.name, AssessmentSessionRoute.name);
        expect(
          find.text(
            blocked
                ? 'Existing assessment question'
                : 'First assessment question',
          ),
          findsOneWidget,
        );
        expect(find.text('Resume that assessment'), findsNothing);
        expect(router.stackData.map((route) => route.name), [
          'TestAssessmentList',
          AssessmentSessionRoute.name,
        ]);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        unawaited(bloc.close());
        await tester.pump();
        semantics.dispose();
      },
    );
  }
}

class _Assessments extends Fake implements AssessmentsRepository {
  _Assessments({this.start});

  final Future<void>? start;
  final started = <(String, bool)>[];
  final resumed = <(String, String)>[];

  @override
  Future<Either<Failure, CanStartResult>> canStart(String slug) async =>
      const Right(CanStartResult(allowed: true));

  @override
  Future<Either<Failure, AssessmentDefinition>> getDefinition(
    String slug,
  ) async => Right(
    AssessmentDefinition(
      slug: slug,
      category: 'Metabolic',
      title: slug,
      shortTitle: slug,
      tagline: '',
      questions: [
        AssessmentQuestion(
          key: 'fixture-question',
          index: start == null ? 2 : 0,
          section: 'Fixture',
          prompt: start == null
              ? 'Existing assessment question'
              : 'First assessment question',
          type: start == null
              ? AssessmentQuestionType.text
              : AssessmentQuestionType.radio,
          options: const [AssessmentOption(value: 'yes', label: 'Yes')],
        ),
      ],
      ctas: const [],
    ),
  );

  @override
  Future<Either<Failure, AssessmentSession>> startSession(
    String slug, {
    bool retake = false,
  }) async {
    if (start != null) await start;
    started.add((slug, retake));
    if (slug == 'phq9') {
      return const Left(
        ValidationFailure(
          error: 'Finish your other assessment before starting a new one.',
          code: 'assessment_in_progress',
          details: {'blocking_slug': 'hypertension'},
        ),
      );
    }
    return Right(
      AssessmentSession(
        id: start == null ? 'existing-assessment' : 'new-assessment',
        assessmentSlug: slug,
        status: AssessmentSessionStatus.inProgress,
        currentIndex: start == null ? 2 : 0,
        totalQuestions: 5,
        completionPct: start == null ? 40 : 0,
      ),
    );
  }

  @override
  Future<Either<Failure, List<AssessmentAnswer>>> getAnswers(
    String slug,
    String sessionId,
  ) async {
    resumed.add((slug, sessionId));
    return const Right([]);
  }
}
