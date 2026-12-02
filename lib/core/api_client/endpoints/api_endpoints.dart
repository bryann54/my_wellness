class ApiEndpoints {
  ApiEndpoints._();

  //  Auth
  static const String authLogin = '/api/auth/login/';
  static const String authLogout = '/api/auth/logout/';
  static const String authLogoutAll = '/api/auth/logout-all/';
  static const String authSignup = '/api/auth/signup/';
  static const String authSignupConfirm = '/api/auth/signup/confirm/';
  static const String authSignupPhoneConfirm =
      '/api/auth/signup/phone/confirm/';
  static const String authSignupPhoneResend = '/api/auth/signup/phone/resend/';
  static const String authSignupResend = '/api/auth/signup/resend/';
  static const String authTokenRefresh = '/api/auth/token/refresh/';
  static const String authPasswordResetRequest =
      '/api/auth/password-reset/request/';
  static const String authPasswordResetConfirm =
      '/api/auth/password-reset/confirm/';
  static const String authKyc = '/api/auth/verify-id/';

  // DHA Shared Health Record consent
  static const String shrVisitMine = '/api/health-exchange/shr/visits/mine/';
  static String shrVisitVerify(String id) =>
      '/api/health-exchange/shr/visits/$id/verify/';
  static String shrVisitReject(String id) =>
      '/api/health-exchange/shr/visits/$id/reject/';
  static String shrVisitResend(String id) =>
      '/api/health-exchange/shr/visits/$id/resend-otp/';
  static const String shrResyncStatus =
      '/api/health-exchange/shr-resync/status/';
  static const String shrResync = '/api/health-exchange/shr-resync/';
  static const String shrRequestConsent =
      '/api/health-exchange/shr-resync/request-consent/';

  //  Accounts (self-service)
  static const String analyticsOptOut = '/api/auth/analytics-opt-out/';
  static const String changePassword = '/api/auth/change-password/';
  static const String deleteAccount = '/api/auth/delete-account/';
  static const String deleteAccountCancel = '/api/auth/delete-account/cancel/';
  static const String deleteAccountStatus = '/api/auth/delete-account/status/';
  static const String exportData = '/api/auth/export-data/';
  static const String shaConsent = '/api/auth/sha-consent/';
  static const String verifyContactRequest =
      '/api/auth/verify-contact/request/';
  static const String verifyContactConfirm =
      '/api/auth/verify-contact/confirm/';
  static const String updateIdentity = '/api/auth/update-identity/';

  // MFA
  static const String mfaConfirm = '/api/auth/mfa/confirm/';
  static const String mfaDisable = '/api/auth/mfa/disable/';
  static const String mfaEnroll = '/api/auth/mfa/enroll/';
  static const String mfaRegenerateBackupCodes =
      '/api/auth/mfa/regenerate-backup-codes/';
  static const String mfaStatus = '/api/auth/mfa/status/';
  static const String mfaVerify = '/api/auth/mfa/verify/';

  // OTP
  static const String otpRequest = '/api/otp/request/';
  static const String otpVerify = '/api/otp/verify/';
  static const String otpPhoneRequest = '/api/otp/phone/request/';
  static const String otpPhoneVerify = '/api/otp/phone/verify/';
  static const String otpPasswordResetRequest =
      '/api/otp/password-reset/request/';
  static const String otpPasswordResetConfirm =
      '/api/otp/password-reset/confirm/';

  // ─── Vitals: Appointments ─────────────────────────────────────────────
  static const String appointments = '/api/appointments/';
  static String appointmentDetail(String id) => '/api/appointments/$id/';

  // ─── Vitals: Access ───────────────────────────────────────────────────
  static const String vitalsAccess = '/api/vitals/access/';
  static const String vitalsAlertNavigator = '/api/vitals/alert-navigator/';

  // ─── Vitals: Blood pressure ───────────────────────────────────────────
  static const String bloodPressure = '/api/vitals/blood-pressure/';
  static String bloodPressureDetail(String id) =>
      '/api/vitals/blood-pressure/$id/';

  // BP monitoring profile and captures
  static const String bpMonitoringProfile =
      '/api/vitals/bp/monitoring-profile/';
  static const String bpContent = '/api/vitals/bp/content/';
  static const String bpSessions = '/api/vitals/bp/sessions/';
  static String bpSessionDetail(String id) => '/api/vitals/bp/sessions/$id/';
  static String bpSessionSecondReading(String id) =>
      '/api/vitals/bp/sessions/$id/second-reading/';
  static String bpSessionThirdReading(String id) =>
      '/api/vitals/bp/sessions/$id/third-reading/';
  static String bpSessionWellbeing(String id) =>
      '/api/vitals/bp/sessions/$id/wellbeing/';

  // ─── Vitals: Blood sugar ──────────────────────────────────────────────
  static const String bloodSugar = '/api/vitals/blood-sugar/';
  static String bloodSugarDetail(String id) => '/api/vitals/blood-sugar/$id/';

  static const String bloodSugarMonitoringProfile =
      '/api/vitals/blood-sugar/monitoring-profile/';
  static const String bsContent = '/api/vitals/bs/content/';
  static const String bsSessions = '/api/vitals/bs/sessions/';
  static String bsSessionDetail(String id) => '/api/vitals/bs/sessions/$id/';

  // ─── Vitals: shared ───────────────────────────────────────────────────
  static const String vitalsClassifyPreview = '/api/vitals/classify-preview/';
  static const String vitalsReport = '/api/vitals/report/';
  static const String vitalsReportEmail = '/api/vitals/report/email/';
  static const String vitalsReportEmailPrefill =
      '/api/vitals/report/email-prefill/';
  static const String vitalsSummary = '/api/vitals/summary/';

  // ─── Vitals: Referrals from a reading ─────────────────────────────────
  static String referralFromBpReading(String readingId) =>
      '/api/care-navigation/referrals/from-bp-reading/$readingId/';
  static String referralFromBsReading(String readingId) =>
      '/api/care-navigation/referrals/from-bs-reading/$readingId/';

  static String referralFromSession(String sessionId) =>
      '/api/care-navigation/referrals/from-session/$sessionId/';

  static String referralFacilityCandidatesFromBpReading(String readingId) =>
      '/api/care-navigation/referrals/from-bp-reading/$readingId/facility-candidates/';
  static String referralFacilityCandidatesFromBsReading(String readingId) =>
      '/api/care-navigation/referrals/from-bs-reading/$readingId/facility-candidates/';

  // ─── Vitals: Medications ──────────────────────────────────────────────
  static const String medications = '/api/medications/';
  static const String medicationsScan = '/api/medications/scan/';
  static String medicationDetail(String id) => '/api/medications/$id/';
  static String medicationRefill(String id) => '/api/medications/$id/refill/';
  static const String formularySearch = '/api/formulary/search/';

  // ─── Facilities ───────────────────────────────────────────────────────
  static const String facilitySearch = '/api/facilities/patient-search';

  // ─── Assessments ──────────────────────────────────────────────────────
  static const String assessments = '/api/assessments/';
  static const String assessmentHealthChecks =
      '/api/assessments/health-checks/';
  static const String dashboard = '/api/dashboard/';
  static String assessmentDetail(String slug) => '/api/assessments/$slug/';
  static String assessmentOffline(String slug) =>
      '/api/assessments/$slug/offline/';
  static String assessmentCanStart(String slug) =>
      '/api/assessments/$slug/can-start/';
  static String assessmentStartSession(String slug) =>
      '/api/assessments/$slug/session/';
  static String assessmentPreScreening(String slug, String sessionId) =>
      '/api/assessments/$slug/session/$sessionId/pre-screening/';
  static String assessmentAlertNavigator(String slug, String sessionId) =>
      '/api/assessments/$slug/session/$sessionId/alert-navigator/';
  static String assessmentAnswers(String slug, String sessionId) =>
      '/api/assessments/$slug/session/$sessionId/answers/';
  static String assessmentBmiMetrics(String slug, String sessionId) =>
      '/api/assessments/$slug/session/$sessionId/bmi-metrics/';
  static String assessmentReport(String slug, String sessionId) =>
      '/api/assessments/$slug/session/$sessionId/report/';
  static String assessmentReportEmail(String slug, String sessionId) =>
      '/api/assessments/$slug/session/$sessionId/report/email/';
  static String assessmentReportEmailPrefill(String slug, String sessionId) =>
      '/api/assessments/$slug/session/$sessionId/report/email-prefill/';
  static String assessmentScore(String slug, String sessionId) =>
      '/api/assessments/$slug/session/$sessionId/score/';

  // ─── Bookings ─────────────────────────────────────────────────────────
  static const String bookings = '/api/bookings/';
  static const String bookingsFacility = '/api/bookings/facility/';
  static const String bookingsMine = '/api/bookings/mine/';
  static const String bookingsMineAssigned = '/api/bookings/mine-assigned/';
  static const String bookingsUnclaimed = '/api/bookings/unclaimed/';
  static String bookingCheckIn(String bookingId) =>
      '/api/bookings/$bookingId/check-in/';
  static String bookingClaim(String bookingId) =>
      '/api/bookings/$bookingId/claim/';
  static String bookingComplete(String bookingId) =>
      '/api/bookings/$bookingId/complete/';
  static String bookingFollowUp(String bookingId) =>
      '/api/bookings/$bookingId/follow-up/';
  static String bookingTimeline(String bookingId) =>
      '/api/bookings/$bookingId/timeline/';
  static String bookingUnclaim(String bookingId) =>
      '/api/bookings/$bookingId/unclaim/';
  static String bookingFacilityStatus(String bookingId) =>
      '/api/bookings/facility/$bookingId/status/';

  // ─── Doctor Invites ───────────────────────────────────────────────────
  static String doctorInvite(String token) => '/api/doctor-invites/$token/';
  static const String doctorInviteRedeem = '/api/doctor-invites/redeem/';

  // ─── Invite Codes ─────────────────────────────────────────────────────
  static const String inviteCodesInvoices = '/api/invite-codes/invoices/';
  static const String inviteCodesMyCompanyAdminFlag =
      '/api/invite-codes/my-company-admin-flag/';
  static const String inviteCodesMyPackages = '/api/invite-codes/my-packages/';
  static String inviteCode(String token) => '/api/invite-codes/$token/';
  static String inviteCodeRedeem(String token) =>
      '/api/invite-codes/$token/redeem/';
  static String inviteCodeInviteByEmail(String inviteCodeId) =>
      '/api/invite-codes/$inviteCodeId/invite-by-email/';
  static String inviteCodeReports(String inviteCodeId) =>
      '/api/invite-codes/$inviteCodeId/reports/';

  // ─── Payments ─────────────────────────────────────────────────────────
  static const String paymentsMine = '/api/payments/mine/';
  static const String paymentsModuleAccess = '/api/payments/module-access/';
  static const String paymentsPackages = '/api/payments/packages/';
  static const String paymentsServiceCatalog = '/api/payments/service-catalog/';
  static const String paymentsCustomQuote = '/api/payments/custom-quote/';
  static const String paymentsCustomQuoteCheckout =
      '/api/payments/custom-quote/checkout/';
  static const String paymentsStkPush = '/api/payments/stk-push/';
  static const String paymentsC2bConfirmation =
      '/api/payments/c2b/confirmation/';
  static const String paymentsC2bValidation = '/api/payments/c2b/validation/';
  static const String paymentsMpesaCallback = '/api/payments/mpesa-callback/';

  // ─── Health Profile ───────────────────────────────────────────────────
  static const String healthProfile = '/api/health-profile/';
  static const String clinicalMedicalHistory =
      '/api/clinical/my-medical-history/';

  // ─── Health Exchange ──────────────────────────────────────────────────
  static const String healthExchangeClinicVisitNotifications =
      '/api/health-exchange/clinic-visit-notifications/';
  static const String healthExchangeMySummary =
      '/api/health-exchange/my-summary/';
  static const String healthExchangeShaEligibility =
      '/api/health-exchange/sha-eligibility/';
  static const String afyaConnectResyncStatus =
      '/api/health-exchange/afyaconnect-resync/status/';
  static const String afyaConnectResync =
      '/api/health-exchange/afyaconnect-resync/';

  // ─── Chatbot ──────────────────────────────────────────────────────────
  static const String chatbotMessage = '/api/chatbot/message/';

  // ─── Geography ────────────────────────────────────────────────────────
  static const String geographyConstituencies =
      '/api/geography/constituencies/';
  static const String geographyCounties = '/api/geography/counties/';
  static const String geographySubCounties = '/api/geography/sub-counties/';
  static const String geographyWards = '/api/geography/wards/';
  // ─── Offline Sync (batch endpoints)
  static String assessmentOfflineBatch(String slug, String sessionId) =>
      '/api/assessments/$slug/session/$sessionId/answers/batch/';

  static const String vitalsOfflineBp = '/api/vitals/blood-pressure/';
  static const String vitalsOfflineBs = '/api/vitals/blood-sugar/';
  // ─── Notifications (Push) ─────────────────────────────────────────────
  static const String pushSubscribe = '/api/push/subscribe/';
  static const String pushVapidPublicKey = '/api/push/vapid-public-key/';
  static const String pushPreferences = '/api/push/preferences/';
  static const String pushPartnerNotifications =
      '/api/push/partner-notifications/';
  static const String pushPartnerNotificationsMine =
      '/api/push/partner-notifications/mine/';
  static String pushPartnerNotification(String notificationId) =>
      '/api/push/partner-notifications/$notificationId/';
  static String pushPartnerNotificationLookup(String token) =>
      '/api/push/partner-notifications/lookup/$token/';
  // ─── Bookings ─────────────────────────────────────────────────────────
  static const String bookingsCreate = '/api/bookings/';
  static String bookingSecondOpinionEncounter(String id) =>
      '/api/bookings/$id/second-opinion-encounter/';

  // ─── Facilities (patient-reachable) ───────────────────────────────────
  static const String facilitiesMatch = '/api/facilities/match/';
  static const String facilitiesPatientSearch =
      '/api/facilities/patient-search/';
  static const String facilitiesCreate = '/api/facilities/create/';

  // ─── Care-navigation referrals ────────────────────────────────────────
  static const String referralsMine = '/api/care-navigation/referrals/mine/';
  static String referralDetail(String id) =>
      '/api/care-navigation/referrals/$id/';
  static String referralFacilityCandidatesFromSession(String sessionId) =>
      '/api/care-navigation/referrals/from-session/$sessionId/facility-candidates/';
}
