import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:my_wellness/common/helpers/base_usecase.dart';
import 'package:my_wellness/common/utils/functions.dart';
import 'package:my_wellness/features/account/domain/entities/health_profile.dart';
import 'package:my_wellness/features/account/domain/usecases/cancel_account_deletion_usecase.dart';
import 'package:my_wellness/features/account/domain/usecases/change_language_usecase.dart';
import 'package:my_wellness/features/account/domain/usecases/delete_account_usecase.dart';
import 'package:my_wellness/features/account/domain/usecases/export_data_usecase.dart';
import 'package:my_wellness/features/account/domain/usecases/get_profile_usecase.dart';
import 'package:my_wellness/features/account/domain/usecases/update_profile_usecase.dart';

part 'account_event.dart';
part 'account_state.dart';

@injectable
class AccountBloc extends Bloc<AccountEvent, AccountState> {
  final GetProfileUsecase _getProfile;
  final UpdateProfileUseCase _updateProfile;
  final ChangeLanguageUseCase _changeLanguage;
  final DeleteAccountUseCase _deleteAccount;
  final CancelAccountDeletionUseCase _cancelDeletion;
  final ExportDataUseCase _exportData;
  final _profileRequests = <bool>{};
  final _pendingProfileRefresh = <bool>{};
  int _sessionGeneration = 0;
  int _profileRevision = 0;
  // final SubscriptionsBloc _subscriptionsBloc;
  // final AuthBloc _authBloc;

  AccountBloc(
    this._getProfile,
    this._updateProfile,
    this._changeLanguage,
    this._deleteAccount,
    this._cancelDeletion,
    this._exportData,
    // this._authBloc,
  ) : super(const AccountState()) {
    on<FetchProfileEvent>(_onFetchProfile);
    on<ResetAccountEvent>((_, emit) {
      _sessionGeneration++;
      _profileRequests.clear();
      _pendingProfileRefresh.clear();
      emit(AccountState(currentLang: state.currentLang));
    });
    on<UpdateProfileEvent>(_onUpdateProfile);
    on<ChangeLanguageEvent>(_onChangeLanguage);
    on<DeleteAccountEvent>(_onDeleteAccount);
    on<CancelAccountDeletionEvent>(_onCancelDeletion);
    on<ExportDataEvent>(_onExportData);
    on<ClearErrorEvent>((event, emit) {
      emit(
        state.copyWith(
          status: AccountStatus.initial,
          clearError: true,
          clearSuccess: true,
        ),
      );
    });
  }

  Future<void> _onFetchProfile(
    FetchProfileEvent event,
    Emitter<AccountState> emit,
  ) async {
    final raw = event.raw;
    final cached = raw ? state.settingsProfile : state.profile;
    if (!event.force && cached != null) return;
    if (!_profileRequests.add(raw)) {
      if (event.force) _pendingProfileRefresh.add(raw);
      return;
    }
    final generation = _sessionGeneration;
    final revision = _profileRevision;
    emit(
      raw
          ? state.copyWith(
              settingsStatus: AccountStatus.loading,
              clearSettingsError: true,
            )
          : state.copyWith(
              status: AccountStatus.loading,
              clearError: true,
              clearSuccess: true,
            ),
    );
    try {
      final result = await _getProfile(NoParams(), raw: raw);
      if (generation != _sessionGeneration || emit.isDone) return;
      if (revision != _profileRevision) {
        // A save completed after this read started.
        if (!raw) _pendingProfileRefresh.add(raw);
        return;
      }
      result.fold(
        (failure) => emit(
          raw
              ? state.copyWith(
                  settingsStatus: AccountStatus.error,
                  settingsError: mapFailure(failure),
                )
              : state.copyWith(
                  status: AccountStatus.error,
                  errorMessage: mapFailure(failure),
                ),
        ),
        (profile) => emit(
          raw
              ? state.copyWith(
                  settingsStatus: AccountStatus.loaded,
                  settingsProfile: profile,
                )
              : state.copyWith(status: AccountStatus.loaded, profile: profile),
        ),
      );
    } finally {
      if (generation == _sessionGeneration) {
        _profileRequests.remove(raw);
        if (_pendingProfileRefresh.remove(raw) && !isClosed) {
          add(FetchProfileEvent(raw: raw));
        }
      }
    }
  }

  Future<void> _onUpdateProfile(
    UpdateProfileEvent event,
    Emitter<AccountState> emit,
  ) async {
    final fromSettings = event.fromSettings;
    final generation = _sessionGeneration;
    emit(
      fromSettings
          ? state.copyWith(
              settingsStatus: AccountStatus.updating,
              clearSettingsError: true,
            )
          : state.copyWith(status: AccountStatus.updating, clearError: true),
    );
    final result = await _updateProfile(event.updatedData);
    if (generation != _sessionGeneration || emit.isDone) return;
    result.fold(
      (f) => emit(
        fromSettings
            ? state.copyWith(
                settingsStatus: AccountStatus.error,
                settingsError: mapFailure(f),
              )
            : state.copyWith(
                status: AccountStatus.error,
                errorMessage: mapFailure(f),
              ),
      ),
      (profile) {
        _profileRevision++;
        if (fromSettings) {
          emit(
            state.copyWith(
              settingsStatus: AccountStatus.updated,
              settingsProfile: profile,
            ),
          );
          if (state.profile != null) add(const FetchProfileEvent());
        } else {
          emit(
            state.copyWith(
              status: AccountStatus.updated,
              profile: profile,
              settingsStatus: AccountStatus.loaded,
              settingsProfile: profile,
              clearSettingsError: true,
              successMessage: 'Account details updated',
            ),
          );
        }
      },
    );
  }

  Future<void> _onDeleteAccount(
    DeleteAccountEvent event,
    Emitter<AccountState> emit,
  ) async {
    emit(state.copyWith(status: AccountStatus.deleting, clearError: true));
    final result = await _deleteAccount(event.password);
    result.fold(
      (f) => emit(
        state.copyWith(
          status: AccountStatus.error,
          errorMessage: mapFailure(f),
        ),
      ),
      (_) => emit(
        state.copyWith(
          status: AccountStatus.loaded,
          successMessage: 'Account deletion scheduled',
        ),
      ),
    );
  }

  Future<void> _onCancelDeletion(
    CancelAccountDeletionEvent event,
    Emitter<AccountState> emit,
  ) async {
    emit(state.copyWith(status: AccountStatus.cancelling, clearError: true));
    final result = await _cancelDeletion(NoParams());
    result.fold(
      (f) => emit(
        state.copyWith(
          status: AccountStatus.error,
          errorMessage: mapFailure(f),
        ),
      ),
      (_) => emit(
        state.copyWith(
          status: AccountStatus.loaded,
          successMessage: 'Deletion cancelled',
        ),
      ),
    );
  }

  Future<void> _onExportData(
    ExportDataEvent event,
    Emitter<AccountState> emit,
  ) async {
    emit(state.copyWith(status: AccountStatus.exporting, clearError: true));
    final result = await _exportData(NoParams());
    result.fold(
      (f) => emit(
        state.copyWith(
          status: AccountStatus.error,
          errorMessage: mapFailure(f),
        ),
      ),
      (_) => emit(
        state.copyWith(
          status: AccountStatus.loaded,
          successMessage: 'Export requested — check your email',
        ),
      ),
    );
  }

  Future<void> _onChangeLanguage(
    ChangeLanguageEvent event,
    Emitter<AccountState> emit,
  ) async {
    final result = await _changeLanguage(event.langCode);
    result.fold(
      (f) => emit(
        state.copyWith(
          status: AccountStatus.error,
          errorMessage: mapFailure(f),
        ),
      ),
      (_) => emit(state.copyWith(currentLang: event.langCode)),
    );
  }
}
