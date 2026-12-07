import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_wellness/core/errors/failures.dart';
import 'package:my_wellness/features/health_profile/domain/entities/dha_connection.dart';
import 'package:my_wellness/features/health_profile/domain/repositories/dha_connection_repository.dart';
import 'package:my_wellness/features/health_profile/domain/usecases/manage_dha_connection.dart';
import 'package:my_wellness/features/health_profile/presentation/bloc/dha_connection_cubit.dart';

void main() {
  testWidgets('polls a pending request and opens consent only once', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox.shrink());
    final repository = _DhaRepository();
    final cubit = DhaConnectionCubit(ManageDhaConnection(repository));
    final effects = <DhaConnectionEffect>[];
    final subscription = cubit.effects.listen(
      (event) => effects.add(event.effect),
    );

    await cubit.checkStatus();
    await cubit.start();
    expect(repository.actions, [false]);

    repository.current = const DhaConnection(
      hasOpenVisit: false,
      canResync: false,
      recordsFetching: false,
      phoneMissing: false,
      request: DhaConsentRequest.requested,
    );
    await tester.pump(const Duration(seconds: 2));
    expect(effects, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    expect(effects, [DhaConnectionEffect.openConsent]);
    await cubit.consentClosed();
    await tester.pump(const Duration(seconds: 15));
    expect(effects, [DhaConnectionEffect.openConsent]);
    expect(cubit.state.status?.canContinueConsent, isTrue);

    unawaited(subscription.cancel());
    unawaited(cubit.close());
    await tester.pump();
  });

  testWidgets('refreshes history after the POST, after fetching, and at 9s', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox.shrink());
    final repository = _DhaRepository()..current = _active();
    final cubit = DhaConnectionCubit(ManageDhaConnection(repository));
    var reloads = 0;
    final subscription = cubit.effects.listen((event) {
      if (event.effect == DhaConnectionEffect.refreshHistory) reloads++;
    });
    await cubit.checkStatus();
    await cubit.start();
    await tester.pump();
    expect(repository.actions, [true]);
    expect(reloads, 1);

    repository.current = _active();
    await tester.pump(const Duration(seconds: 3));
    expect(reloads, 2);
    await tester.pump(const Duration(seconds: 6));
    expect(reloads, 3);

    unawaited(subscription.cancel());
    unawaited(cubit.close());
    await tester.pump();
  });
}

DhaConnection _active({bool fetching = false}) => DhaConnection(
  hasOpenVisit: true,
  canResync: true,
  recordsFetching: fetching,
  phoneMissing: false,
);

class _DhaRepository implements DhaConnectionRepository {
  final actions = <bool>[];
  DhaConnection current = const DhaConnection(
    hasOpenVisit: false,
    canResync: true,
    recordsFetching: false,
    phoneMissing: false,
  );

  @override
  Future<Either<Failure, DhaConnection>> status() async => Right(current);

  @override
  Future<Either<Failure, Unit>> start({required bool refreshRecords}) async {
    actions.add(refreshRecords);
    current = refreshRecords
        ? _active(fetching: true)
        : const DhaConnection(
            hasOpenVisit: false,
            canResync: false,
            recordsFetching: false,
            phoneMissing: false,
            request: DhaConsentRequest.pending,
          );
    return const Right(unit);
  }
}
