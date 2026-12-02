import 'package:injectable/injectable.dart';
import 'package:my_wellness/core/api_client/client/api_client.dart';
import 'package:my_wellness/core/api_client/endpoints/api_endpoints.dart';
import 'package:my_wellness/features/assessments/data/models/assessment_answer_model.dart';
import 'package:my_wellness/features/assessments/data/models/assessment_definition_model.dart';
import 'package:my_wellness/features/assessments/data/models/assessment_score_model.dart';
import 'package:my_wellness/features/assessments/data/models/assessment_session_model.dart';
import 'package:my_wellness/features/assessments/data/models/assessment_summary_model.dart';
import 'package:my_wellness/features/assessments/data/models/bmi_preview_model.dart';
import 'package:my_wellness/features/assessments/data/models/referral_model.dart';
import 'package:my_wellness/features/assessments/data/models/vitals_access_model.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_answer.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_definition.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_score.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_session.dart';
import 'package:my_wellness/features/assessments/domain/entities/assessment_summary.dart';
import 'package:my_wellness/features/assessments/domain/entities/bmi_preview.dart';
import 'package:my_wellness/features/assessments/domain/entities/referral.dart';
import 'package:my_wellness/features/assessments/domain/entities/vitals_access.dart';
import 'package:my_wellness/features/assessments/domain/repositories/assessments_repository.dart';

abstract class AssessmentsRemoteDataSource {
  Future<VitalsAccess> getVitalsAccess();
  Future<List<AssessmentSummary>> listAssessments();
  Future<CanStartResult> canStart(String slug);
  Future<AssessmentDefinition> getDefinition(String slug);
  Future<AssessmentSession> startSession(String slug, {bool retake = false});
  Future<AssessmentSession> alertNavigator(String slug, String sessionId);
  Future<AssessmentSession> submitCancerPreScreening(
    String slug,
    String sessionId, {
    required String priorCancerHistory,
    required String priorCancerType,
    int? priorCancerYear,
  });
  Future<List<AssessmentAnswer>> getAnswers(String slug, String sessionId);
  Future<Referral?> getReferralForSession(String sessionId);
  Future<SubmitAnswerResult> submitAnswer(
    String slug,
    String sessionId, {
    required String questionKey,
    required int questionIndex,
    required Object answer,
  });
  Future<AssessmentScore> getScore(String slug, String sessionId);
  Future<BmiPreview> previewBmi({
    required String weightKg,
    required String heightCm,
  });
  Future<void> submitBmiMetrics(
    String slug,
    String sessionId, {
    required double weightKg,
    required double heightCm,
  });
  Future<DownloadedReport> downloadReport(String slug, String sessionId);
  Future<String?> getReportEmailPrefill(String slug, String sessionId);
  Future<void> emailReport(String slug, String sessionId, String email);
}

@LazySingleton(as: AssessmentsRemoteDataSource)
class AssessmentsRemoteDataSourceImpl implements AssessmentsRemoteDataSource {
  final ApiClient _api;
  AssessmentsRemoteDataSourceImpl(this._api);

  @override
  Future<VitalsAccess> getVitalsAccess() async {
    final res = await _api.get<Map<String, dynamic>>(
      url: ApiEndpoints.vitalsAccess,
      options: ApiClient.protected,
    );
    return VitalsAccessModel.fromJson(res).toEntity();
  }

  @override
  Future<Referral?> getReferralForSession(String sessionId) async {
    final referrals = await _api.get<List<dynamic>>(
      url: ApiEndpoints.referralsMine,
      options: ApiClient.protected,
    );
    for (final referral in referrals.whereType<Map<String, dynamic>>()) {
      if (referral['session'] == sessionId) {
        return ReferralModel.fromJson(referral).toEntity();
      }
    }
    return null;
  }

  @override
  Future<List<AssessmentSummary>> listAssessments() async {
    final res = await _api.get<List<dynamic>>(
      url: ApiEndpoints.assessments,
      options: ApiClient.open,
    );
    return res
        .map(
          (e) => AssessmentSummaryModel.fromJson(
            e as Map<String, dynamic>,
          ).toEntity(),
        )
        .toList(growable: false);
  }

  @override
  Future<CanStartResult> canStart(String slug) async {
    final res = await _api.get<Map<String, dynamic>>(
      url: ApiEndpoints.assessmentCanStart(slug),
      options: ApiClient.protected,
    );
    return CanStartResult(
      allowed: res['allowed'] as bool? ?? false,
      lastCompletedAt: res['last_completed_at'] as String?,
      nextEligibleAt: res['next_eligible_at'] as String?,
      blockedReason: res['blocked_reason'] as String?,
      priorSlug: res['prior_slug'] as String?,
      priorTitle: res['prior_title'] as String?,
    );
  }

  @override
  Future<AssessmentDefinition> getDefinition(String slug) async {
    final res = await _api.get<Map<String, dynamic>>(
      // The detail endpoint is the normalized assessment-definition
      // contract. The offline endpoint is an engine-specific payload for
      // flows such as STI/UTI and endometriosis and cannot be decoded as an
      // AssessmentDefinitionModel.
      url: ApiEndpoints.assessmentDetail(slug),
      options: ApiClient.protected,
    );
    return AssessmentDefinitionModel.fromJson(res).toEntity();
  }

  @override
  Future<AssessmentSession> startSession(
    String slug, {
    bool retake = false,
  }) async {
    final res = await _api.post<Map<String, dynamic>>(
      url: ApiEndpoints.assessmentStartSession(slug),
      payload: {if (retake) 'retake': true},
      options: ApiClient.protected,
    );
    return AssessmentSessionModel.fromJson(res).toEntity();
  }

  @override
  Future<AssessmentSession> alertNavigator(
    String slug,
    String sessionId,
  ) async {
    final res = await _api.post<Map<String, dynamic>>(
      url: ApiEndpoints.assessmentAlertNavigator(slug, sessionId),
      payload: const {},
      options: ApiClient.protected,
    );
    return AssessmentSessionModel.fromJson(res).toEntity();
  }

  @override
  Future<AssessmentSession> submitCancerPreScreening(
    String slug,
    String sessionId, {
    required String priorCancerHistory,
    required String priorCancerType,
    int? priorCancerYear,
  }) async {
    final res = await _api.post<Map<String, dynamic>>(
      url: ApiEndpoints.assessmentPreScreening(slug, sessionId),
      payload: {
        'prior_cancer_history': priorCancerHistory,
        if (priorCancerType.isNotEmpty) 'prior_cancer_type': priorCancerType,
        'prior_cancer_year': ?priorCancerYear,
      },
      options: ApiClient.protected,
    );
    return AssessmentSessionModel.fromJson(res).toEntity();
  }

  @override
  Future<List<AssessmentAnswer>> getAnswers(
    String slug,
    String sessionId,
  ) async {
    final res = await _api.get<List<dynamic>>(
      url: ApiEndpoints.assessmentAnswers(slug, sessionId),
      options: ApiClient.protected,
    );

    final byKey = <String, Map<String, dynamic>>{
      for (final item in res.whereType<Map<String, dynamic>>())
        if (item['question_key'] is String)
          item['question_key'] as String: item,
    };
    return byKey.values
        .map((e) => AssessmentAnswerModel.fromJson(e).toEntity())
        .toList(growable: false);
  }

  @override
  Future<SubmitAnswerResult> submitAnswer(
    String slug,
    String sessionId, {
    required String questionKey,
    required int questionIndex,
    required Object answer,
  }) async {
    final res = await _api.post<Map<String, dynamic>>(
      url: ApiEndpoints.assessmentAnswers(slug, sessionId),
      payload: {'question_index': questionIndex, 'answer': answer},
      options: ApiClient.protected,
    );
    return SubmitAnswerResult(
      nextIndex: res['next_index'] as int? ?? questionIndex + 1,
      terminate: res['terminate'] as bool? ?? false,
      completed: res['completed'] as bool? ?? false,
      reference: res['reference'] as String?,
    );
  }

  @override
  Future<AssessmentScore> getScore(String slug, String sessionId) async {
    final res = await _api.get<Map<String, dynamic>>(
      url: ApiEndpoints.assessmentScore(slug, sessionId),
      options: ApiClient.protected,
    );
    return AssessmentScoreModel.fromJson(res).toEntity();
  }

  @override
  Future<BmiPreview> previewBmi({
    required String weightKg,
    required String heightCm,
  }) async {
    final res = await _api.post<Map<String, dynamic>>(
      url: ApiEndpoints.vitalsClassifyPreview,
      payload: {'weight_kg': weightKg, 'height_cm': heightCm},
      options: ApiClient.protected,
    );
    return BmiPreviewModel.fromJson(res).toEntity();
  }

  @override
  Future<void> submitBmiMetrics(
    String slug,
    String sessionId, {
    required double weightKg,
    required double heightCm,
  }) async {
    await _api.post<Map<String, dynamic>>(
      url: ApiEndpoints.assessmentBmiMetrics(slug, sessionId),
      payload: {'weight_kg': weightKg, 'height_cm': heightCm},
      options: ApiClient.protected,
    );
  }

  @override
  Future<DownloadedReport> downloadReport(String slug, String sessionId) async {
    final res = await _api.postBytes(
      url: ApiEndpoints.assessmentReport(slug, sessionId),
      payload: const {},
      options: ApiClient.protected,
    );
    final cd = res.headers['content-disposition']?.firstOrNull;
    String? filename;
    if (cd != null) {
      final match = RegExp(r'filename="?([^";]+)"?').firstMatch(cd);
      filename = match?.group(1);
    }
    final hint = res.headers['x-pdf-password-hint']?.firstOrNull;
    return DownloadedReport(
      bytes: res.bytes,
      filename: filename,
      passwordHint: hint,
    );
  }

  @override
  Future<String?> getReportEmailPrefill(String slug, String sessionId) async {
    final res = await _api.get<Map<String, dynamic>>(
      url: ApiEndpoints.assessmentReportEmailPrefill(slug, sessionId),
      options: ApiClient.protected,
    );
    return res['email'] as String?;
  }

  @override
  Future<void> emailReport(String slug, String sessionId, String email) async {
    await _api.post<Map<String, dynamic>>(
      url: ApiEndpoints.assessmentReportEmail(slug, sessionId),
      payload: {'email': email},
      options: ApiClient.protected,
    );
  }
}
