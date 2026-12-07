import 'package:injectable/injectable.dart';
import 'package:my_wellness/core/api_client/client/api_client.dart';
import 'package:my_wellness/core/api_client/endpoints/api_endpoints.dart';
import 'package:my_wellness/features/health_profile/data/models/dha_connection_model.dart';

@lazySingleton
class DhaConnectionRemoteDataSource {
  const DhaConnectionRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  Future<DhaConnectionModel> status() async => DhaConnectionModel.fromJson(
    await _apiClient.get<Map<String, dynamic>>(
      url: ApiEndpoints.shrResyncStatus,
      options: ApiClient.protected,
    ),
  );

  Future<void> start({required bool refreshRecords}) async {
    await _apiClient.post<Map<String, dynamic>>(
      url: refreshRecords
          ? ApiEndpoints.shrResync
          : ApiEndpoints.shrRequestConsent,
      options: ApiClient.protected,
    );
  }
}
