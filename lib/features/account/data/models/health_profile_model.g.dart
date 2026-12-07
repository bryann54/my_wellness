// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_profile_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HealthProfileModel _$HealthProfileModelFromJson(Map<String, dynamic> json) =>
    HealthProfileModel(
      email: _stringFromJson(json['email']),
      fullName: _stringFromJson(json['full_name']),
      phone: _stringFromJson(json['phone']),
      accountPhone: json['account_phone'] == null
          ? ''
          : _stringFromJson(json['account_phone']),
      countryOfResidence: json['country_of_residence'] == null
          ? 'KE'
          : _stringFromJson(json['country_of_residence']),
      emailVerified: json['email_verified'] == null
          ? false
          : _boolFromJson(json['email_verified']),
      phoneVerified: json['phone_verified'] == null
          ? false
          : _boolFromJson(json['phone_verified']),
      pendingContactVerifications:
          (json['pending_contact_verifications'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      age: _intFromJson(json['age']),
      ageStale: json['age_stale'] == null
          ? false
          : _boolFromJson(json['age_stale']),
      dateOfBirth: json['date_of_birth'] as String?,
      weightKg: _doubleFromJson(json['weight_kg']),
      heightCm: _doubleFromJson(json['height_cm']),
      bmiStale: json['bmi_stale'] == null
          ? false
          : _boolFromJson(json['bmi_stale']),
      bmiPromptDue: json['bmi_prompt_due'] == null
          ? false
          : _boolFromJson(json['bmi_prompt_due']),
      gender: _stringFromJson(json['gender']),
      county: json['county'] as String?,
      subCounty: _intFromJson(json['sub_county']),
      constituency: _intFromJson(json['constituency']),
      ward: _intFromJson(json['ward']),
      occupation: json['occupation'] == null
          ? ''
          : _stringFromJson(json['occupation']),
      memberCode: _stringFromJson(json['member_code']),
      healthProfileCompleted: json['health_profile_completed'] == null
          ? false
          : _boolFromJson(json['health_profile_completed']),
      hasHypertension: _boolOrNullFromJson(json['has_hypertension']),
      onHtnMedication: _boolOrNullFromJson(json['on_htn_medication']),
      htnMedications: json['htn_medications'] == null
          ? ''
          : _stringFromJson(json['htn_medications']),
      hasDiabetes: _boolOrNullFromJson(json['has_diabetes']),
      onDmMedication: _boolOrNullFromJson(json['on_dm_medication']),
      dmMedications: json['dm_medications'] == null
          ? ''
          : _stringFromJson(json['dm_medications']),
      htnOnboardingSeen: json['htn_onboarding_seen'] == null
          ? false
          : _boolFromJson(json['htn_onboarding_seen']),
      dmOnboardingSeen: json['dm_onboarding_seen'] == null
          ? false
          : _boolFromJson(json['dm_onboarding_seen']),
      shaBeneficiaryId: json['sha_beneficiary_id'] == null
          ? ''
          : _stringFromJson(json['sha_beneficiary_id']),
      shaBeneficiaryIdType: json['sha_beneficiary_id_type'] == null
          ? ''
          : _stringFromJson(json['sha_beneficiary_id_type']),
      shaNumber: json['sha_number'] == null
          ? ''
          : _stringFromJson(json['sha_number']),
      shaEligibilityCheckable: json['sha_eligibility_checkable'] == null
          ? false
          : _boolFromJson(json['sha_eligibility_checkable']),
      nationalIdNumber: _stringOrNullFromJson(json['national_id_number']),
      nationalIdType: json['national_id_type'] == null
          ? ''
          : _stringFromJson(json['national_id_type']),
      nationalIdCountry: json['national_id_country'] == null
          ? ''
          : _stringFromJson(json['national_id_country']),
      profileProgress: json['profile_progress'] as Map<String, dynamic>?,
      analyticsOptOut: json['analytics_opt_out'] == null
          ? false
          : _boolFromJson(json['analytics_opt_out']),
      shaDataSharingConsent: json['sha_data_sharing_consent'] == null
          ? false
          : _boolFromJson(json['sha_data_sharing_consent']),
    );

Map<String, dynamic> _$HealthProfileModelToJson(HealthProfileModel instance) =>
    <String, dynamic>{
      'email': instance.email,
      'full_name': instance.fullName,
      'phone': instance.phone,
      'account_phone': instance.accountPhone,
      'country_of_residence': instance.countryOfResidence,
      'email_verified': instance.emailVerified,
      'phone_verified': instance.phoneVerified,
      'pending_contact_verifications': instance.pendingContactVerifications,
      'age': instance.age,
      'age_stale': instance.ageStale,
      'date_of_birth': instance.dateOfBirth,
      'weight_kg': instance.weightKg,
      'height_cm': instance.heightCm,
      'bmi_stale': instance.bmiStale,
      'bmi_prompt_due': instance.bmiPromptDue,
      'gender': instance.gender,
      'county': instance.county,
      'sub_county': instance.subCounty,
      'constituency': instance.constituency,
      'ward': instance.ward,
      'occupation': instance.occupation,
      'member_code': instance.memberCode,
      'health_profile_completed': instance.healthProfileCompleted,
      'has_hypertension': instance.hasHypertension,
      'on_htn_medication': instance.onHtnMedication,
      'htn_medications': instance.htnMedications,
      'has_diabetes': instance.hasDiabetes,
      'on_dm_medication': instance.onDmMedication,
      'dm_medications': instance.dmMedications,
      'htn_onboarding_seen': instance.htnOnboardingSeen,
      'dm_onboarding_seen': instance.dmOnboardingSeen,
      'sha_beneficiary_id': instance.shaBeneficiaryId,
      'sha_beneficiary_id_type': instance.shaBeneficiaryIdType,
      'sha_number': instance.shaNumber,
      'sha_eligibility_checkable': instance.shaEligibilityCheckable,
      'national_id_number': instance.nationalIdNumber,
      'national_id_type': instance.nationalIdType,
      'national_id_country': instance.nationalIdCountry,
      'profile_progress': instance.profileProgress,
      'analytics_opt_out': instance.analyticsOptOut,
      'sha_data_sharing_consent': instance.shaDataSharingConsent,
    };
