import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/features/notifications/data/notification_service.dart';
import 'package:my_wellness/features/notifications/domain/repositories/notification_preferences_repository.dart';
import 'package:my_wellness/features/notifications/domain/usecases/notification_preferences_usecases.dart';
import 'package:my_wellness/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:my_wellness/features/notifications/presentation/widgets/notification_permission_sheet.dart';

void main() {
  testWidgets('device push switch opens system settings in both directions', (
    tester,
  ) async {
    const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
    final messenger = tester.binding.defaultBinaryMessenger;
    final nativeCalls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      nativeCalls.add(call.method);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final service = _DeviceNotifications();
    final bloc = NotificationsBloc(
      service,
      NotificationPreferencesUseCases(_UnusedPreferencesRepository()),
    );
    addTearDown(() async {
      await bloc.close();
      await service.dispose();
    });
    await tester.runAsync(AppLocalizations.preloadSupportedLocales);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [AppLocalizations.delegate],
        home: Scaffold(
          body: BlocProvider.value(
            value: bloc,
            child: const NotificationPermissionSheet(embedded: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final toggle = find.byType(SwitchListTile);
    expect(find.text('Push notifications on this device'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(nativeCalls, ['openAppSettings']);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);

    service.permission = NotificationPermission.granted;
    bloc.add(const RefreshPermissionEvent());
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(nativeCalls, ['openAppSettings', 'openAppSettings']);
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);

    service.permission = NotificationPermission.denied;
    bloc.add(const RefreshPermissionEvent());
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    expect(tester.takeException(), isNull);
  });
}

class _DeviceNotifications extends NotificationService {
  _DeviceNotifications() : super('widget-test');

  NotificationPermission permission = NotificationPermission.unknown;

  @override
  Future<NotificationPermission> readPermission() async => permission;
}

class _UnusedPreferencesRepository extends Fake
    implements NotificationPreferencesRepository {}
