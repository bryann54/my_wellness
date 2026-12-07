import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:my_wellness/core/errors/exceptions.dart';
import 'package:my_wellness/core/errors/failures.dart';
import 'package:my_wellness/features/auth/data/datasources/auth_local_datasource.dart';
import 'package:my_wellness/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:my_wellness/features/auth/data/models/auth_session_model.dart';
import 'package:my_wellness/features/auth/data/models/signup_request_model.dart';
import 'package:my_wellness/features/auth/domain/entities/auth_session_entity.dart';
import 'package:my_wellness/features/auth/domain/entities/signup_result_entity.dart';
import 'package:my_wellness/features/auth/domain/entities/sign_in_result_entity.dart';
import 'package:my_wellness/features/auth/domain/entities/signup_pending_entity.dart';
import 'package:my_wellness/features/auth/domain/entities/user_entity.dart';
import 'package:my_wellness/features/auth/domain/entities/verified_identity.dart';
import 'package:my_wellness/features/auth/domain/repositories/auth_repository.dart';

@LazySingleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remote;
  final AuthLocalDataSource _local;

  AuthRepositoryImpl(this._remote, this._local);

  @override
  Future<Either<Failure, SignInResultEntity>> signIn({
    required String identifier,
    required String password,
  }) async {
    try {
      final response = await _remote.login(
        identifier: identifier,
        password: password,
      );

      if (response['mfa_required'] == true) {
        final token = response['mfa_token'] as String?;
        if (token == null || token.isEmpty) {
          return const Left(GeneralFailure(error: 'Invalid MFA challenge'));
        }
        return Right(SignInResultEntity(mfaToken: token));
      }

      final session = AuthSessionModel.fromJson(response);

      await _local.saveTokens(access: session.access, refresh: session.refresh);

      return Right(SignInResultEntity(session: session.toEntity()));
    } on ValidationException catch (e) {
      final details = e.details;
      if (e.code == 'email_not_confirmed') {
        final email = details?['email']?.toString();
        if (email != null && email.isNotEmpty) {
          return Right(
            SignInResultEntity(
              pendingSignup: SignupPendingEntity(
                channel: SignupChannel.email,
                destination: email,
                message: e.responseMessage,
              ),
            ),
          );
        }
      }
      if (e.code == 'phone_not_verified') {
        final phone = details?['phone']?.toString();
        if (phone != null && phone.isNotEmpty) {
          return Right(
            SignInResultEntity(
              pendingSignup: SignupPendingEntity(
                channel: SignupChannel.phone,
                destination: phone,
                message: e.responseMessage,
              ),
            ),
          );
        }
      }
      return Left(
        ValidationFailure(error: e.responseMessage ?? '', code: e.code),
      );
    } on UnauthorizedException {
      return const Left(UnauthorizedFailure());
    } on ServerException catch (e) {
      return Left(GeneralFailure(error: e.message ?? 'Server error'));
    } catch (e) {
      return Left(
        GeneralFailure(error: e.toString().replaceFirst('Exception: ', '')),
      );
    }
  }

  @override
  Future<Either<Failure, AuthSessionEntity>> verifyMfa({
    required String mfaToken,
    String? code,
    String? backupCode,
  }) async {
    try {
      final session = await _remote.verifyMfa(
        mfaToken: mfaToken,
        code: code,
        backupCode: backupCode,
      );
      await _saveSession(session);
      return Right(session.toEntity());
    } on ValidationException catch (e) {
      return Left(
        ValidationFailure(error: e.responseMessage ?? '', code: e.code),
      );
    } on NetworkException {
      return const Left(NetworkFailure());
    } on Exception catch (e) {
      return Left(GeneralFailure(error: e.toString()));
    }
  }

  @override
  Future<Either<Failure, VerifiedIdentity>> verifyIdentity({
    required String idType,
    required String idNumber,
  }) async {
    try {
      final model = await _remote.verifyIdentity(
        idType: idType,
        idNumber: idNumber,
      );
      return Right(model.toEntity());
    } on ValidationException catch (e) {
      return Left(
        ValidationFailure(error: e.responseMessage ?? '', code: e.code),
      );
    } on ServerException catch (e) {
      return Left(GeneralFailure(error: e.message ?? 'Verification failed'));
    } catch (e) {
      return Left(GeneralFailure(error: e.toString()));
    }
  }

  @override
  Future<Either<Failure, SignupResultEntity>> signUp(
    SignupRequestModel req,
  ) async {
    try {
      final pendingModel = await _remote.signup(req);
      if (pendingModel.hasSession) {
        final session = pendingModel.toSessionModel();
        await _saveSession(session);
        return Right(SignupResultEntity(session: session.toEntity()));
      }
      if (pendingModel.expectsSession ||
          pendingModel.channel == null ||
          (pendingModel.nextStep != null && !pendingModel.expectsOtp)) {
        return const Left(
          GeneralFailure(error: 'Signup response was incomplete'),
        );
      }
      final fallbackDestination = req.email ?? req.phone ?? '';
      final pendingEntity = pendingModel.toEntity(
        fallbackDestination: fallbackDestination,
      );

      return Right(SignupResultEntity(pending: pendingEntity));
    } on ValidationException catch (e) {
      return Left(
        ValidationFailure(error: e.responseMessage ?? '', code: e.code),
      );
    } on NetworkException {
      return const Left(NetworkFailure());
    } on ServerException catch (e) {
      return Left(GeneralFailure(error: e.message ?? 'Server error'));
    } catch (e) {
      return Left(GeneralFailure(error: e.toString()));
    }
  }

  @override
  Future<Either<Failure, AuthSessionEntity>> confirmSignupEmail({
    required String email,
    required String code,
  }) async {
    try {
      final session = await _remote.confirmSignupEmail(
        email: email,
        code: code,
      );
      await _saveSession(session);
      return Right(session.toEntity());
    } on ValidationException catch (e) {
      return Left(
        ValidationFailure(error: e.responseMessage ?? '', code: e.code),
      );
    } catch (e) {
      return Left(GeneralFailure(error: e.toString()));
    }
  }

  @override
  Future<Either<Failure, AuthSessionEntity>> confirmSignupPhone({
    required String phone,
    required String code,
  }) async {
    try {
      final session = await _remote.confirmSignupPhone(
        phone: phone,
        code: code,
      );
      await _saveSession(session);
      return Right(session.toEntity());
    } on ValidationException catch (e) {
      return Left(
        ValidationFailure(error: e.responseMessage ?? '', code: e.code),
      );
    } catch (e) {
      return Left(GeneralFailure(error: e.toString()));
    }
  }

  Future<void> _saveSession(AuthSessionModel session) async {
    await _local.saveTokens(access: session.access, refresh: session.refresh);
  }

  @override
  Future<Either<Failure, void>> resendSignupEmail({
    required String email,
  }) async {
    try {
      await _remote.resendSignupEmail(email: email);
      return const Right(null);
    } catch (e) {
      return Left(GeneralFailure(error: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> resendSignupPhone({
    required String phone,
  }) async {
    try {
      await _remote.resendSignupPhone(phone: phone);
      return const Right(null);
    } catch (e) {
      return Left(GeneralFailure(error: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> signOut({bool allDevices = false}) async {
    try {
      final refresh = await _local.getRefreshToken();

      await _local.clearAuthData();

      if (refresh != null) {
        try {
          if (allDevices) {
            await _remote
                .logoutAll(refresh: refresh)
                .timeout(const Duration(seconds: 5));
          } else {
            await _remote
                .logout(refresh: refresh)
                .timeout(const Duration(seconds: 5));
          }
        } catch (_) {
          // Swallowed intentionally — user is already logged out locally.
        }
      }

      return const Right(null);
    } catch (e) {
      return const Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, void>> requestPasswordReset({
    required String identifier,
    String? channel,
  }) async {
    try {
      await _remote.requestPasswordReset(
        identifier: identifier,
        channel: channel,
      );
      return const Right(null);
    } on ValidationException catch (e) {
      return Left(
        ValidationFailure(error: e.responseMessage ?? '', code: e.code),
      );
    } catch (e) {
      return Left(GeneralFailure(error: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> confirmPasswordReset({
    required String identifier,
    required String code,
    required String newPassword,
  }) async {
    try {
      await _remote.confirmPasswordReset(
        identifier: identifier,
        code: code,
        newPassword: newPassword,
      );
      return const Right(null);
    } on ValidationException catch (e) {
      return Left(
        ValidationFailure(error: e.responseMessage ?? '', code: e.code),
      );
    } catch (e) {
      return Left(GeneralFailure(error: e.toString()));
    }
  }

  @override
  Future<Either<Failure, UserEntity?>> getCurrentUser() async {
    try {
      final user = await _local.getUser();
      return Right(user?.toEntity());
    } catch (e) {
      return Left(GeneralFailure(error: e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> refreshToken() async {
    try {
      final refresh = await _local.getRefreshToken();
      if (refresh == null) return const Left(UnauthorizedFailure());

      final session = await _remote.refresh(refresh);
      await _local.saveTokens(access: session.access, refresh: session.refresh);
      return Right(session.access);
    } on UnauthorizedException {
      await _local.clearAuthData();
      return const Left(UnauthorizedFailure());
    } on ValidationException {
      await _local.clearAuthData();
      return const Left(UnauthorizedFailure());
    } on NetworkException {
      return const Left(NetworkFailure());
    } on ServerException {
      return const Left(ServerFailure());
    } catch (e) {
      return Left(GeneralFailure(error: e.toString()));
    }
  }
}
