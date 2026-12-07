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
  final String? settingsError;
  final String? errorMessage;
  final String? successMessage;
  final String currentLang;

  const AccountState({
    this.status = AccountStatus.initial,
    this.profile,
    this.settingsProfile,
    this.settingsStatus = AccountStatus.initial,
    this.settingsError,
    this.errorMessage,
    this.successMessage,
    this.currentLang = 'en',
  });

  AccountState copyWith({
    AccountStatus? status,
    HealthProfile? profile,
    HealthProfile? settingsProfile,
    AccountStatus? settingsStatus,
    String? settingsError,
    bool clearSettingsError = false,
    String? errorMessage,
    String? successMessage,
    String? currentLang,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return AccountState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      settingsProfile: settingsProfile ?? this.settingsProfile,
      settingsStatus: settingsStatus ?? this.settingsStatus,
      settingsError: clearSettingsError
          ? null
          : (settingsError ?? this.settingsError),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess
          ? null
          : (successMessage ?? this.successMessage),
      currentLang: currentLang ?? this.currentLang,
    );
  }

  @override
  List<Object?> get props => [
    status,
    profile,
    settingsProfile,
    settingsStatus,
    settingsError,
    errorMessage,
    successMessage,
    currentLang,
  ];
}
