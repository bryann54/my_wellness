import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:my_wellness/features/health_profile/domain/entities/dha_connection.dart';
import 'package:my_wellness/features/health_profile/domain/usecases/manage_dha_connection.dart';

typedef DhaConnectionView = ({DhaConnection? status, bool sending});

enum DhaConnectionEffect {
  refreshHistory,
  refreshRequested,
  openConsent,
  error,
  notice,
  phoneMissing,
}

@injectable
class DhaConnectionCubit extends Cubit<DhaConnectionView> {
  DhaConnectionCubit(this._connection) : super((status: null, sending: false));

  final ManageDhaConnection _connection;
  final _effects =
      StreamController<
        ({DhaConnectionEffect effect, String? message})
      >.broadcast();

  Stream<({DhaConnectionEffect effect, String? message})> get effects =>
      _effects.stream;
  Timer? _poll;
  Timer? _historyBackstop;
  bool _checking = false;
  bool _followConsent = false;
  bool _awaitingConsent = false;
  String? _lastMessage;

  Future<void> checkStatus() async {
    if (isClosed || _checking || _awaitingConsent || state.sending) return;
    _checking = true;
    try {
      final status = await _connection.status();
      if (isClosed || status == null) return;
      final previous = state.status;
      emit((status: status, sending: false));
      if (previous?.recordsFetching == true && !status.recordsFetching) {
        _notify(DhaConnectionEffect.refreshHistory);
      }
      if (status.request == DhaConsentRequest.pending) _followConsent = true;
      if (status.request == DhaConsentRequest.requested && _followConsent) {
        continueConsent();
      }
      final message = status.message;
      if (message != null && message.isNotEmpty && _lastMessage != message) {
        _notify(DhaConnectionEffect.notice, message);
      } else if ((message == null || message.isEmpty) &&
          status.request == DhaConsentRequest.noPhone &&
          previous?.request != DhaConsentRequest.noPhone) {
        _notify(DhaConnectionEffect.phoneMissing);
      }
      _lastMessage = message;
    } finally {
      _checking = false;
      _schedulePoll();
    }
  }

  Future<void> consentClosed() async {
    _awaitingConsent = false;
    await checkStatus();
  }

  void continueConsent() {
    final status = state.status;
    if (status == null || !status.canContinueConsent || _awaitingConsent) {
      return;
    }
    _poll?.cancel();
    _followConsent = false;
    _awaitingConsent = true;
    _notify(DhaConnectionEffect.openConsent);
  }

  Future<void> start() async {
    final status = state.status;
    if (status == null ||
        !status.canRequest ||
        state.sending ||
        _checking ||
        _awaitingConsent) {
      return;
    }
    _poll?.cancel();
    emit((status: status, sending: true));
    final result = await _connection.start(refreshRecords: status.hasOpenVisit);
    if (isClosed) return;
    emit((status: status, sending: false));
    if (!result.succeeded) {
      _notify(DhaConnectionEffect.error, result.message);
    } else if (status.hasOpenVisit) {
      _notify(DhaConnectionEffect.refreshRequested);
      _notify(DhaConnectionEffect.refreshHistory);
      _historyBackstop?.cancel();
      _historyBackstop = Timer(
        const Duration(seconds: 9),
        () => _notify(DhaConnectionEffect.refreshHistory),
      );
    } else {
      _followConsent = true;
    }
    await checkStatus();
  }

  void _schedulePoll() {
    if (isClosed || _awaitingConsent) return;
    final status = state.status;
    final fast =
        status?.recordsFetching == true ||
        status?.request == DhaConsentRequest.pending;
    _poll?.cancel();
    _poll = Timer(Duration(seconds: fast ? 3 : 15), checkStatus);
  }

  void _notify(DhaConnectionEffect effect, [String? message]) =>
      _effects.add((effect: effect, message: message));

  @override
  Future<void> close() async {
    _poll?.cancel();
    _historyBackstop?.cancel();
    await super.close();
    await _effects.close();
  }
}
