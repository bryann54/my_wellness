import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/core/errors/failures.dart';
import 'package:my_wellness/features/account/presentation/bloc/account_bloc.dart';
import 'package:my_wellness/features/bookings/domain/entities/referral.dart';
import 'package:my_wellness/features/bookings/domain/repositories/bookings_repository.dart';
import 'package:my_wellness/features/bookings/presentation/pages/referral_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('referral route loads without a parent BookingsBloc', (
    tester,
  ) async {
    final repository = _BookingsRepository();
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      dotenv.loadFromString(envString: 'BASE_URL=https://example.test');
      await configureDependencies();
      await getIt.unregister<BookingsRepository>();
      getIt.registerSingleton<BookingsRepository>(repository);
    });
    addTearDown(getIt.reset);

    await tester.pumpWidget(
      BlocProvider(
        create: (_) => getIt<AccountBloc>(),
        child: const MaterialApp(
          home: ReferralDetailScreen(referralId: 'referral-1'),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(repository.requestedId, 'referral-1');
    expect(find.text('Referral not found'), findsOneWidget);
  });
}

class _BookingsRepository implements BookingsRepository {
  String? requestedId;

  @override
  Future<Either<Failure, Referral>> getReferral(String id) async {
    requestedId = id;
    return const Left(GeneralFailure(error: 'Referral not found'));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
