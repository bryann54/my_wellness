import 'package:json_annotation/json_annotation.dart';
import 'package:my_wellness/features/account/domain/entities/health_profile.dart';

part 'health_profile_model.g.dart';

int? _intFromJson(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

double? _doubleFromJson(Object? value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

bool _boolFromJson(Object? value, {bool fallback = false}) {
  if (value == null) return fallback;
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final s = value.trim().toLowerCase();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
  }
  return fallback;
}

bool? _boolOrNullFromJson(Object? value) {
  if (value == null) return null;
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final s = value.trim().toLowerCase();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
  }
  return null;
}

String _stringFromJson(Object? value, {String fallback = ''}) {
  if (value == null) return fallback;
  return value.toString();
}

String? _stringOrNullFromJson(Object? value) {
  if (value == null) return null;
  final s = value.toString();
  return s.isEmpty ? null : s;
}

@JsonSerializable()
class HealthProfileModel {
  @JsonKey(fromJson: _stringFromJson)
  final String email;

  @JsonKey(name: 'full_name', fromJson: _stringFromJson)
  final String fullName;

  @JsonKey(fromJson: _stringFromJson)
  final String phone;

  @JsonKey(name: 'account_phone', fromJson: _stringFromJson)
  final String accountPhone;

  @JsonKey(name: 'country_of_residence', fromJson: _stringFromJson)
  final String countryOfResidence;

  @JsonKey(name: 'email_verified', fromJson: _boolFromJson)
  final bool emailVerified;

  @JsonKey(name: 'phone_verified', fromJson: _boolFromJson)
  final bool phoneVerified;

  @JsonKey(name: 'pending_contact_verifications')
  final List<String> pendingContactVerifications;

  @JsonKey(fromJson: _intFromJson)
  final int? age;

  @JsonKey(name: 'age_stale', fromJson: _boolFromJson)
  final bool ageStale;

  @JsonKey(name: 'date_of_birth')
  final String? dateOfBirth;

  @JsonKey(name: 'weight_kg', fromJson: _doubleFromJson)
  final double? weightKg;

  @JsonKey(name: 'height_cm', fromJson: _doubleFromJson)
  final double? heightCm;

  @JsonKey(name: 'bmi_stale', fromJson: _boolFromJson)
  final bool bmiStale;

  @JsonKey(name: 'bmi_prompt_due', fromJson: _boolFromJson)
  final bool bmiPromptDue;

  @JsonKey(fromJson: _stringFromJson)
  final String gender;

  final String? county;

  @JsonKey(name: 'sub_county', fromJson: _intFromJson)
  final int? subCounty;

  @JsonKey(fromJson: _intFromJson)
  final int? constituency;

  @JsonKey(fromJson: _intFromJson)
  final int? ward;

  @JsonKey(fromJson: _stringFromJson)
  final String occupation;

  @JsonKey(name: 'member_code', fromJson: _stringFromJson)
  final String memberCode;

  @JsonKey(name: 'health_profile_completed', fromJson: _boolFromJson)
  final bool healthProfileCompleted;

  @JsonKey(name: 'has_hypertension', fromJson: _boolOrNullFromJson)
  final bool? hasHypertension;

  @JsonKey(name: 'on_htn_medication', fromJson: _boolOrNullFromJson)
  final bool? onHtnMedication;

  @JsonKey(name: 'htn_medications', fromJson: _stringFromJson)
  final String htnMedications;

  @JsonKey(name: 'has_diabetes', fromJson: _boolOrNullFromJson)
  final bool? hasDiabetes;

  @JsonKey(name: 'on_dm_medication', fromJson: _boolOrNullFromJson)
  final bool? onDmMedication;

  @JsonKey(name: 'dm_medications', fromJson: _stringFromJson)
  final String dmMedications;

  @JsonKey(name: 'htn_onboarding_seen', fromJson: _boolFromJson)
  final bool htnOnboardingSeen;

  @JsonKey(name: 'dm_onboarding_seen', fromJson: _boolFromJson)
  final bool dmOnboardingSeen;

  @JsonKey(name: 'sha_beneficiary_id', fromJson: _stringFromJson)
  final String shaBeneficiaryId;

  @JsonKey(name: 'sha_beneficiary_id_type', fromJson: _stringFromJson)
  final String shaBeneficiaryIdType;

  @JsonKey(name: 'sha_number', fromJson: _stringFromJson)
  final String shaNumber;

  @JsonKey(name: 'sha_eligibility_checkable', fromJson: _boolFromJson)
  final bool shaEligibilityCheckable;

  @JsonKey(name: 'national_id_number', fromJson: _stringOrNullFromJson)
  final String? nationalIdNumber;

  @JsonKey(name: 'national_id_type', fromJson: _stringFromJson)
  final String nationalIdType;

  @JsonKey(name: 'national_id_country', fromJson: _stringFromJson)
  final String nationalIdCountry;

  @JsonKey(name: 'profile_progress')
  final Map<String, dynamic>? profileProgress;

  @JsonKey(name: 'analytics_opt_out', fromJson: _boolFromJson)
  final bool analyticsOptOut;

  @JsonKey(name: 'sha_data_sharing_consent', fromJson: _boolFromJson)
  final bool shaDataSharingConsent;

  const HealthProfileModel({
    required this.email,
    required this.fullName,
    required this.phone,
    this.accountPhone = '',
    this.countryOfResidence = 'KE',
    this.emailVerified = false,
    this.phoneVerified = false,
    this.pendingContactVerifications = const [],
    this.age,
    this.ageStale = false,
    this.dateOfBirth,
    this.weightKg,
    this.heightCm,
    this.bmiStale = false,
    this.bmiPromptDue = false,
    required this.gender,
    this.county,
    this.subCounty,
    this.constituency,
    this.ward,
    this.occupation = '',
    required this.memberCode,
    this.healthProfileCompleted = false,
    this.hasHypertension,
    this.onHtnMedication,
    this.htnMedications = '',
    this.hasDiabetes,
    this.onDmMedication,
    this.dmMedications = '',
    this.htnOnboardingSeen = false,
    this.dmOnboardingSeen = false,
    this.shaBeneficiaryId = '',
    this.shaBeneficiaryIdType = '',
    this.shaNumber = '',
    this.shaEligibilityCheckable = false,
    this.nationalIdNumber,
    this.nationalIdType = '',
    this.nationalIdCountry = '',
    this.profileProgress,
    this.analyticsOptOut = false,
    this.shaDataSharingConsent = false,
  });

  factory HealthProfileModel.fromJson(Map<String, dynamic> json) =>
      _$HealthProfileModelFromJson(json);

  Map<String, dynamic> toJson() => _$HealthProfileModelToJson(this);

  HealthProfile toEntity() => HealthProfile(
    email: email,
    fullName: fullName,
    phone: phone,
    accountPhone: accountPhone,
    countryOfResidence: countryOfResidence,
    emailVerified: emailVerified,
    phoneVerified: phoneVerified,
    pendingContactVerifications: pendingContactVerifications,
    age: age,
    ageStale: ageStale,
    dateOfBirth: dateOfBirth,
    weightKg: weightKg,
    heightCm: heightCm,
    bmiStale: bmiStale,
    bmiPromptDue: bmiPromptDue,
    gender: gender,
    county: county,
    subCounty: subCounty,
    constituency: constituency,
    ward: ward,
    occupation: occupation,
    memberCode: memberCode,
    healthProfileCompleted: healthProfileCompleted,
    hasHypertension: hasHypertension,
    onHtnMedication: onHtnMedication,
    htnMedications: htnMedications,
    hasDiabetes: hasDiabetes,
    onDmMedication: onDmMedication,
    dmMedications: dmMedications,
    htnOnboardingSeen: htnOnboardingSeen,
    dmOnboardingSeen: dmOnboardingSeen,
    shaBeneficiaryId: shaBeneficiaryId,
    shaBeneficiaryIdType: shaBeneficiaryIdType,
    shaNumber: shaNumber,
    shaEligibilityCheckable: shaEligibilityCheckable,
    nationalIdNumber: nationalIdNumber,
    nationalIdType: nationalIdType,
    nationalIdCountry: nationalIdCountry,
    progress: switch (profileProgress) {
      {
        'filled': final int filled,
        'total': final int total,
        'percent': final int percent,
      } =>
        (filled: filled, total: total, percent: percent),
      _ => null,
    },
    analyticsOptOut: analyticsOptOut,
    shaDataSharingConsent: shaDataSharingConsent,
  );
}
