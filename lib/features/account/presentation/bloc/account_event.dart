part of 'account_bloc.dart';

abstract class AccountEvent extends Equatable {
  const AccountEvent();

  @override
  List<Object?> get props => [];
}

class FetchProfileEvent extends AccountEvent {
  final bool raw;

  /// Use false when opening a screen to reuse the current session's snapshot.
  final bool force;
  const FetchProfileEvent({this.raw = false, this.force = true});

  @override
  List<Object?> get props => [raw, force];
}

class ResetAccountEvent extends AccountEvent {
  const ResetAccountEvent();
}

class UpdateProfileEvent extends AccountEvent {
  final Map<String, dynamic> updatedData;
  final bool fromSettings;
  const UpdateProfileEvent({
    required this.updatedData,
    this.fromSettings = false,
  });

  @override
  List<Object?> get props => [updatedData, fromSettings];
}

class DeleteAccountEvent extends AccountEvent {
  final String password;
  const DeleteAccountEvent(this.password);

  @override
  List<Object?> get props => [password];
}

class CancelAccountDeletionEvent extends AccountEvent {
  const CancelAccountDeletionEvent();
}

class ExportDataEvent extends AccountEvent {
  const ExportDataEvent();
}

class ChangeLanguageEvent extends AccountEvent {
  final String langCode;
  const ChangeLanguageEvent({required this.langCode});

  @override
  List<Object?> get props => [langCode];
}

class ClearErrorEvent extends AccountEvent {
  const ClearErrorEvent();
}
