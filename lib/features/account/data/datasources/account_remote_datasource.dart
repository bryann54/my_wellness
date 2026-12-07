// lib/features/account/data/datasources/account_remote_datasource.dart

import 'package:file_picker/file_picker.dart';
import 'package:injectable/injectable.dart';
import 'package:my_wellness/core/errors/exceptions.dart';
import 'package:my_wellness/core/api_client/client/api_client.dart';
import 'package:my_wellness/core/api_client/endpoints/api_endpoints.dart';
import 'package:my_wellness/features/account/data/models/health_profile_model.dart';
import 'package:my_wellness/features/account/domain/entities/health_profile.dart';

abstract class AccountRemoteDataSource {
  Future<HealthProfile> getProfile({bool raw = false});

  /// PATCH the current user's health profile. The server identifies the
  /// user from the auth token — do not pass a user id here.
  Future<HealthProfile> updateProfile(Map<String, dynamic> data);

  /// Schedule the account for deletion (grace-period flow).
  Future<void> requestAccountDeletion(String password);

  /// Cancel a pending account deletion.
  Future<void> cancelAccountDeletion();

  /// Ask the server to export the user's data.
  Future<void> exportData();
  Future<bool> saveExport(String format);
  Future<void> changePassword(String currentPassword, String newPassword);
  Future<void> signOutEverywhere();
  Future<DateTime?> deletionDate();
  Future<HealthProfile> setPrivacyPreference(String key, bool enabled);
  Future<void> requestContactVerification(String channel);
  Future<void> confirmContactVerification(String channel, String code);
}

@LazySingleton(as: AccountRemoteDataSource)
class AccountRemoteDataSourceImpl implements AccountRemoteDataSource {
  final ApiClient _apiClient;

  AccountRemoteDataSourceImpl(this._apiClient);

  @override
  Future<HealthProfile> getProfile({bool raw = false}) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      url: ApiEndpoints.healthProfile,
      query: raw ? {'raw': 1} : null,
      options: ApiClient.protected,
    );
    return HealthProfileModel.fromJson(response).toEntity();
  }

  @override
  Future<HealthProfile> updateProfile(Map<String, dynamic> data) async {
    final response = await _apiClient.patch<Map<String, dynamic>>(
      url: ApiEndpoints.healthProfile,
      payload: data,
      options: ApiClient.protected,
    );
    return HealthProfileModel.fromJson(response).toEntity();
  }

  @override
  Future<void> requestAccountDeletion(String password) async {
    await _apiClient.post(
      url: ApiEndpoints.deleteAccount,
      payload: {'password': password},
      options: ApiClient.protected,
    );
  }

  @override
  Future<void> cancelAccountDeletion() async {
    await _apiClient.post(
      url: ApiEndpoints.deleteAccountCancel,
      options: ApiClient.protected,
    );
  }

  @override
  Future<void> exportData() async {
    await saveExport('json');
  }

  @override
  Future<bool> saveExport(String format) async {
    final file = await _apiClient.postBytes(
      url: '${ApiEndpoints.exportData}?export_format=$format',
      options: ApiClient.protected,
    );
    final disposition = file.headers['content-disposition']?.firstOrNull ?? '';
    final name = RegExp(
      r'filename="([^"]+)"',
    ).firstMatch(disposition)?.group(1);
    if (name == null ||
        name.contains('/') ||
        name.contains('\\') ||
        file.bytes.isEmpty) {
      throw ServerException('Could not generate your data export.');
    }
    return await FilePicker.saveFile(fileName: name, bytes: file.bytes) != null;
  }

  @override
  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    await _apiClient.post(
      url: ApiEndpoints.changePassword,
      payload: {
        'current_password': currentPassword,
        'new_password': newPassword,
      },
      options: ApiClient.protected,
    );
  }

  @override
  Future<void> signOutEverywhere() async {
    await _apiClient.post(
      url: ApiEndpoints.authLogoutAll,
      options: ApiClient.protected,
    );
  }

  @override
  Future<DateTime?> deletionDate() async {
    final data = await _apiClient.get<Map<String, dynamic>>(
      url: ApiEndpoints.deleteAccountStatus,
      options: ApiClient.protected,
    );
    if (data['pending'] != true) return null;
    return DateTime.parse(data['scheduled_for'] as String);
  }

  @override
  Future<HealthProfile> setPrivacyPreference(String key, bool enabled) async {
    final url = switch (key) {
      'analytics_opt_out' => ApiEndpoints.analyticsOptOut,
      'sha_data_sharing_consent' => ApiEndpoints.shaConsent,
      _ => throw ArgumentError.value(key),
    };
    final data = await _apiClient.patch<Map<String, dynamic>>(
      url: url,
      payload: {key: enabled},
      options: ApiClient.protected,
    );
    return HealthProfileModel.fromJson(data).toEntity();
  }

  @override
  Future<void> requestContactVerification(String channel) async {
    await _apiClient.post(
      url: ApiEndpoints.verifyContactRequest,
      payload: {'channel': channel},
      options: ApiClient.protected,
    );
  }

  @override
  Future<void> confirmContactVerification(String channel, String code) async {
    await _apiClient.post(
      url: ApiEndpoints.verifyContactConfirm,
      payload: {'channel': channel, 'code': code},
      options: ApiClient.protected,
    );
  }
}
