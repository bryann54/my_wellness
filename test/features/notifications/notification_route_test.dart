import 'package:flutter_test/flutter_test.dart';
import 'package:my_wellness/features/notifications/domain/entities/app_notification.dart';

void main() {
  test('uses the notification URL over its type', () {
    for (final path in [
      '/billing/payments',
      '/bookings/booking-1',
      '/visits/visit-1/follow-up',
      '/assessments/sti-uti-followup/start',
      '/assessments/phq9/complete?source=push',
    ]) {
      expect(
        parseNotificationRoute({'url': path, 'type': 'medication_dose'}),
        Uri.parse(path),
      );
    }
  });

  test('defaults to Dashboard for missing or unsupported destinations', () {
    for (final url in [
      null,
      '',
      42,
      '/unknown',
      '//example.com/billing/payments',
      'https://example.com/billing/payments',
      '/bookings/%2Foutside',
    ]) {
      expect(
        parseNotificationRoute({'url': url, 'type': 'vitals_reminder'}).path,
        '/dashboard',
      );
    }
  });
}
