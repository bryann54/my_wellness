import 'package:equatable/equatable.dart';

/// A notification as the app understands it.
class AppNotification extends Equatable {
  final String id;
  final String title;
  final String body;
  final Uri route;
  final DateTime receivedAt;
  final bool openedByUser;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.route,
    required this.receivedAt,
    this.openedByUser = false,
  });

  @override
  List<Object?> get props => [id, title, body, route, receivedAt, openedByUser];
}

/// A relative destination supplied by OneSignal, or Dashboard by default.
Uri parseNotificationRoute(Map<String, dynamic> data) {
  final dashboard = Uri(path: '/dashboard');
  final url = data['url'];
  if (url is! String) return dashboard;
  final uri = Uri.tryParse(url.trim());
  if (uri == null ||
      uri.hasScheme ||
      uri.hasAuthority ||
      !uri.path.startsWith('/')) {
    return dashboard;
  }

  final supported = switch (uri.pathSegments) {
    ['billing', 'payments'] => true,
    ['bookings', final id] => _isRouteSegment(id),
    ['visits', final id, 'follow-up'] => _isRouteSegment(id),
    ['assessments', final slug, 'start' || 'complete'] => _isRouteSegment(slug),
    _ => false,
  };
  return supported ? uri : dashboard;
}

bool _isRouteSegment(String value) =>
    RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(value);
