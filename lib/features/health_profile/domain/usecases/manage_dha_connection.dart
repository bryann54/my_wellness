import 'package:injectable/injectable.dart';
import 'package:my_wellness/core/errors/failures.dart';
import 'package:my_wellness/features/health_profile/domain/entities/dha_connection.dart';
import 'package:my_wellness/features/health_profile/domain/repositories/dha_connection_repository.dart';

@lazySingleton
class ManageDhaConnection {
  const ManageDhaConnection(this._repository);

  final DhaConnectionRepository _repository;

  Future<({String? message, bool succeeded})> start({
    required bool refreshRecords,
  }) async {
    final result = await _repository.start(refreshRecords: refreshRecords);
    return result.fold(
      (failure) => (
        message: switch (failure) {
          ValidationFailure(:final error) => error,
          _ => null,
        },
        succeeded: false,
      ),
      (_) => (message: null, succeeded: true),
    );
  }

  Future<DhaConnection?> status() async =>
      (await _repository.status()).fold((_) => null, (status) => status);
}
