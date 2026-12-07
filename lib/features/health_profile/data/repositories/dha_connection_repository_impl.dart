import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:my_wellness/core/errors/exceptions.dart';
import 'package:my_wellness/core/errors/failures.dart';
import 'package:my_wellness/features/health_profile/data/datasources/dha_connection_remote_datasource.dart';
import 'package:my_wellness/features/health_profile/domain/entities/dha_connection.dart';
import 'package:my_wellness/features/health_profile/domain/repositories/dha_connection_repository.dart';

@LazySingleton(as: DhaConnectionRepository)
class DhaConnectionRepositoryImpl implements DhaConnectionRepository {
  const DhaConnectionRepositoryImpl(this._remote);

  final DhaConnectionRemoteDataSource _remote;

  @override
  Future<Either<Failure, DhaConnection>> status() async {
    try {
      return Right((await _remote.status()).toEntity());
    } on Exception {
      return const Left(ServerFailure());
    }
  }

  @override
  Future<Either<Failure, Unit>> start({required bool refreshRecords}) async {
    try {
      await _remote.start(refreshRecords: refreshRecords);
      return const Right(unit);
    } on ValidationException catch (error) {
      final message = error.responseMessage;
      return message == null
          ? const Left(ServerFailure())
          : Left(ValidationFailure(error: message));
    } on Exception {
      return const Left(ServerFailure());
    }
  }
}
