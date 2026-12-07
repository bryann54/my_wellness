import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/common/widgets/shimmer.dart';
import 'package:my_wellness/features/account/domain/entities/health_profile.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/profile_details_shimmer.dart';
import 'package:my_wellness/features/account/presentation/widgets/profile_details/verified_identity_section.dart';

void main() {
  testWidgets('profile loading placeholder fits a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();

    await tester.runAsync(AppLocalizations.preloadSupportedLocales);
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: [AppLocalizations.delegate],
        home: Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: ProfileDetailsShimmer(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(Shimmer), findsOneWidget);
    expect(find.bySemanticsLabel('Loading...'), findsOneWidget);
    semantics.dispose();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Swahili profile labels render without leaking locale keys', (
    tester,
  ) async {
    await tester.runAsync(AppLocalizations.preloadSupportedLocales);
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('sw'),
        supportedLocales: [Locale('en'), Locale('sw')],
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: SingleChildScrollView(
            child: VerifiedIdentitySection(
              profile: HealthProfile(
                email: '',
                fullName: 'Test Profile',
                phone: '',
                gender: 'female',
                memberCode: '',
                nationalIdNumber: '12345678',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(VerifiedIdentitySection));
    expect(
      find.text(AppLocalizations.t(context, 'auth.gender').toUpperCase()),
      findsOneWidget,
    );
    expect(
      find.text(AppLocalizations.t(context, 'auth.dateOfBirth').toUpperCase()),
      findsOneWidget,
    );
    expect(AppLocalizations.t(context, 'settings.logOutSub'), isNotEmpty);
    expect(AppLocalizations.t(context, 'auth.logoutsub'), isEmpty);
    expect(AppLocalizations.t(context, 'profile.gender'), isEmpty);
    expect(find.text('profile.dateOfBirth'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
