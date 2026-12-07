enum DhaConsentRequest { pending, requested, noPhone, notPossible }

class DhaConnection {
  const DhaConnection({
    required this.hasOpenVisit,
    required this.canResync,
    required this.recordsFetching,
    required this.phoneMissing,
    this.nextEligibleAt,
    this.request,
    this.message,
  });

  final bool hasOpenVisit;
  final bool canResync;
  final bool recordsFetching;
  final bool phoneMissing;
  final DateTime? nextEligibleAt;
  final DhaConsentRequest? request;
  final String? message;

  bool get canRequest =>
      canResync && !recordsFetching && request != DhaConsentRequest.pending;

  bool get canContinueConsent =>
      !hasOpenVisit &&
      !recordsFetching &&
      request == DhaConsentRequest.requested;
}
