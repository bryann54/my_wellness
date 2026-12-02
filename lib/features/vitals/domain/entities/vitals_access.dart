import 'package:equatable/equatable.dart';

class VitalsAccess extends Equatable {
  final bool hasAccess;
  final bool demoRestricted;
  final String? state;
  final String? navigatorAlertedAt;

  const VitalsAccess({
    required this.hasAccess,
    required this.demoRestricted,
    this.state,
    this.navigatorAlertedAt,
  });

  bool get navigatorAlerted =>
      navigatorAlertedAt != null && navigatorAlertedAt!.isNotEmpty;

  bool get isDemoLocked =>
      !hasAccess &&
      (state == 'demo_locked' || (state == null && demoRestricted));

  bool get requiresMonitoring => !hasAccess && !isDemoLocked;

  @override
  List<Object?> get props => [
    hasAccess,
    demoRestricted,
    state,
    navigatorAlertedAt,
  ];
}
