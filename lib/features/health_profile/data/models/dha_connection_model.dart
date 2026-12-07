import 'package:json_annotation/json_annotation.dart';
import 'package:my_wellness/features/health_profile/domain/entities/dha_connection.dart';

part 'dha_connection_model.g.dart';

@JsonSerializable(
  checked: true,
  createToJson: false,
  fieldRename: FieldRename.snake,
)
class DhaConnectionModel {
  const DhaConnectionModel({
    this.hasOpenVisit = false,
    this.canResync = false,
    this.recordsFetching = false,
    this.dhaPhoneMissing = false,
    this.nextEligibleAt,
    this.consentRequestStatus,
    this.consentRequestMessage,
  });

  factory DhaConnectionModel.fromJson(Map<String, dynamic> json) =>
      _$DhaConnectionModelFromJson(json);

  final bool hasOpenVisit;
  final bool canResync;
  final bool recordsFetching;
  final bool dhaPhoneMissing;
  final DateTime? nextEligibleAt;
  final String? consentRequestStatus;
  final String? consentRequestMessage;

  DhaConnection toEntity() => DhaConnection(
    hasOpenVisit: hasOpenVisit,
    canResync: canResync,
    recordsFetching: recordsFetching,
    phoneMissing: dhaPhoneMissing,
    nextEligibleAt: nextEligibleAt,
    request: switch (consentRequestStatus) {
      'pending' => DhaConsentRequest.pending,
      'requested' => DhaConsentRequest.requested,
      'no_dha_phone' => DhaConsentRequest.noPhone,
      'not_possible' => DhaConsentRequest.notPossible,
      _ => null,
    },
    message: consentRequestMessage,
  );
}
