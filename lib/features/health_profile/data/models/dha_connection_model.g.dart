// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dha_connection_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DhaConnectionModel _$DhaConnectionModelFromJson(Map<String, dynamic> json) =>
    $checkedCreate(
      'DhaConnectionModel',
      json,
      ($checkedConvert) {
        final val = DhaConnectionModel(
          hasOpenVisit: $checkedConvert(
            'has_open_visit',
            (v) => v as bool? ?? false,
          ),
          canResync: $checkedConvert('can_resync', (v) => v as bool? ?? false),
          recordsFetching: $checkedConvert(
            'records_fetching',
            (v) => v as bool? ?? false,
          ),
          dhaPhoneMissing: $checkedConvert(
            'dha_phone_missing',
            (v) => v as bool? ?? false,
          ),
          nextEligibleAt: $checkedConvert(
            'next_eligible_at',
            (v) => v == null ? null : DateTime.parse(v as String),
          ),
          consentRequestStatus: $checkedConvert(
            'consent_request_status',
            (v) => v as String?,
          ),
          consentRequestMessage: $checkedConvert(
            'consent_request_message',
            (v) => v as String?,
          ),
        );
        return val;
      },
      fieldKeyMap: const {
        'hasOpenVisit': 'has_open_visit',
        'canResync': 'can_resync',
        'recordsFetching': 'records_fetching',
        'dhaPhoneMissing': 'dha_phone_missing',
        'nextEligibleAt': 'next_eligible_at',
        'consentRequestStatus': 'consent_request_status',
        'consentRequestMessage': 'consent_request_message',
      },
    );
