import 'package:my_wellness/core/errors/failures.dart';
import 'package:equatable/equatable.dart';
import 'package:my_wellness/features/auth/domain/entities/signup_pending_entity.dart';
import 'package:my_wellness/features/auth/domain/entities/user_entity.dart';
import 'package:my_wellness/features/auth/domain/entities/verified_identity.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
  awaitingSignupConfirmation,
  passwordResetRequested,
  passwordResetCompleted,
  mfaRequired,
  mfaExpired,
}

enum KycStatus { idle, verifying, verified, error }

class AuthState extends Equatable {
  final AuthStatus status;
  final UserEntity? user;
  final Failure? errorFailure;
  final SignupPendingEntity? pendingSignup;
  final String? mfaToken;
  final bool shrLinkagePending;

  final KycStatus kycStatus;
  final VerifiedIdentity? verifiedIdentity;
  final Failure? kycError;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.errorFailure,
    this.pendingSignup,
    this.mfaToken,
    this.shrLinkagePending = false,
    this.kycStatus = KycStatus.idle,
    this.verifiedIdentity,
    this.kycError,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserEntity? user,
    Failure? errorFailure,
    SignupPendingEntity? pendingSignup,
    KycStatus? kycStatus,
    VerifiedIdentity? verifiedIdentity,
    Failure? kycError,
    bool clearUser = false,
    bool clearError = false,
    bool clearPending = false,
    String? mfaToken,
    bool clearMfa = false,
    bool clearVerifiedIdentity = false,
    bool clearKycError = false,
    bool? shrLinkagePending,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : user ?? this.user,
      errorFailure: clearError ? null : errorFailure ?? this.errorFailure,
      pendingSignup: clearPending ? null : pendingSignup ?? this.pendingSignup,
      mfaToken: clearMfa ? null : mfaToken ?? this.mfaToken,
      kycStatus: kycStatus ?? this.kycStatus,
      verifiedIdentity: clearVerifiedIdentity
          ? null
          : verifiedIdentity ?? this.verifiedIdentity,
      kycError: clearKycError ? null : kycError ?? this.kycError,
      shrLinkagePending: shrLinkagePending ?? this.shrLinkagePending,
    );
  }

  @override
  List<Object?> get props => [
    status,
    user,
    errorFailure,
    pendingSignup,
    mfaToken,
    kycStatus,
    verifiedIdentity,
    kycError,
    shrLinkagePending,
  ];
}
