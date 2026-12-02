import 'package:json_annotation/json_annotation.dart';
import 'package:my_wellness/features/vitals/domain/entities/vitals_access.dart';

part 'vitals_access_model.g.dart';

@JsonSerializable()
class VitalsAccessModel {
  @JsonKey(name: 'has_access')
  final bool hasAccess;

  @JsonKey(name: 'demo_restricted')
  final bool demoRestricted;

  final String? state;

  @JsonKey(name: 'navigator_alerted_at')
  final String? navigatorAlertedAt;

  const VitalsAccessModel({
    required this.hasAccess,
    required this.demoRestricted,
    this.state,
    this.navigatorAlertedAt,
  });

  factory VitalsAccessModel.fromJson(Map<String, dynamic> json) =>
      _$VitalsAccessModelFromJson(json);

  Map<String, dynamic> toJson() => _$VitalsAccessModelToJson(this);

  VitalsAccess toEntity() => VitalsAccess(
    hasAccess: hasAccess,
    demoRestricted: demoRestricted,
    state: state,
    navigatorAlertedAt: navigatorAlertedAt,
  );
}
