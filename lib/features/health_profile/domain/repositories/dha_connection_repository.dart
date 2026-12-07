import 'package:dartz/dartz.dart';
import 'package:my_wellness/core/errors/failures.dart';
import 'package:my_wellness/features/health_profile/domain/entities/dha_connection.dart';

abstract class DhaConnectionRepository {
  Future<Either<Failure, DhaConnection>> status();
  Future<Either<Failure, Unit>> start({required bool refreshRecords});
}
