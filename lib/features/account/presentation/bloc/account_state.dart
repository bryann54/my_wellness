part of 'account_bloc.dart';

enum AccountStatus {
  initial,
  loading,
  loaded,
  updating,
  updated,
  deleting,
  deleted,
  cancelling,
  exporting,
  error,
}

class AccountState extends Equatable {
  final AccountStatus status;
  final HealthProfile? profile;

  /// The unmasked account-settings snapshot, separate from the vitals profile.
  final HealthProfile? settingsProfile;
  final AccountStatus settingsStatus;
  final Failure? settingsFailure;
  final Failure? errorFailure;
  final String? successMessageKey;
  final String currentLang;

  const AccountState({
    this.status = AccountStatus.initial,
    this.profile,
    this.settingsProfile,
    this.settingsStatus = AccountStatus.initial,
    this.settingsFailure,
    this.errorFailure,
    this.successMessageKey,
    this.currentLang = 'en',
  });

  AccountState copyWith({
    AccountStatus? status,
    HealthProfile? profile,
    HealthProfile? settingsProfile,
    AccountStatus? settingsStatus,
    Failure? settingsFailure,
    bool clearSettingsFailure = false,
    Failure? errorFailure,
    String? successMessageKey,
    String? currentLang,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return AccountState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      settingsProfile: settingsProfile ?? this.settingsProfile,
      settingsStatus: settingsStatus ?? this.settingsStatus,
      settingsFailure: clearSettingsFailure
          ? null
          : (settingsFailure ?? this.settingsFailure),
      errorFailure: clearError ? null : (errorFailure ?? this.errorFailure),
      successMessageKey: clearSuccess
          ? null
          : (successMessageKey ?? this.successMessageKey),
      currentLang: currentLang ?? this.currentLang,
    );
  }

  @override
  List<Object?> get props => [
    status,
    profile,
    settingsProfile,
    settingsStatus,
    settingsFailure,
    errorFailure,
    successMessageKey,
    currentLang,
  ];
}
