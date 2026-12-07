import 'package:flutter/material.dart';
import 'package:my_wellness/common/widgets/app_snackbar.dart';
import 'package:my_wellness/core/api_client/client/api_client.dart';
import 'package:my_wellness/core/api_client/endpoints/api_endpoints.dart';
import 'package:my_wellness/core/di/injector.dart';
import 'package:my_wellness/features/account/presentation/widgets/account_settings_actions.dart';
import 'package:qr/qr.dart';

class TwoStepVerification extends StatefulWidget {
  const TwoStepVerification({super.key});

  @override
  State<TwoStepVerification> createState() => _TwoStepVerificationState();
}

class _TwoStepVerificationState extends State<TwoStepVerification> {
  final _client = getIt<ApiClient>();
  late Future<bool> _status = _load();
  bool _busy = false;

  Future<bool> _load() async {
    final data = await _client.get<Map<String, dynamic>>(
      url: ApiEndpoints.mfaStatus,
      options: ApiClient.protected,
    );
    return data['enabled'] == true;
  }

  Future<void> _run(Future<void> Function() work, String fallback) async {
    setState(() => _busy = true);
    try {
      await work();
    } catch (error) {
      if (mounted) {
        AppSnackbar.error(context, accountActionError(error, fallback));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _enroll() => _run(() async {
    final enrollment = await _client.post<Map<String, dynamic>>(
      url: ApiEndpoints.mfaEnroll,
      options: ApiClient.protected,
    );
    if (!mounted) return;
    final qr = QrImage(
      QrCode.fromData(
        data: enrollment['otpauth_url'] as String,
        errorCorrectLevel: QrErrorCorrectLevel.M,
      ),
    );
    List<String> codes = [];
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AccountInputDialog(
        title: 'Enter the 6-digit code to confirm',
        description:
            "Scan this with your authenticator app. Can't scan it? Enter this code:",
        extra: Column(
          children: [
            Center(
              child: CustomPaint(
                size: const Size.square(172),
                painter: _QrPainter(qr),
              ),
            ),
            SelectableText(enrollment['secret'] as String),
          ],
        ),
        fields: const ['Authenticator code'],
        actionLabel: 'Confirm & turn on',
        busyLabel: 'Confirming…',
        codeOnly: true,
        enabled: (values) => values.single.length == 6,
        submit: (values) async {
          final result = await _client.post<Map<String, dynamic>>(
            url: ApiEndpoints.mfaConfirm,
            payload: {'code': values.single},
            options: ApiClient.protected,
          );
          codes = List<String>.from(result['backup_codes'] as List);
        },
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _status = Future.value(true));
    AppSnackbar.success(context, 'Two-step verification is on');
    await _showBackupCodes(codes);
  }, 'Could not start two-step verification.');

  Future<void> _manage({required bool regenerate}) => _run(() async {
    List<String> codes = [];
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AccountInputDialog(
        title: regenerate
            ? 'Regenerate backup codes'
            : 'Turn two-step verification off',
        description: regenerate
            ? 'Enter your password to regenerate backup codes.'
            : 'Enter your password to turn two-step verification off.',
        fields: const ['Current password'],
        actionLabel: 'Confirm',
        busyLabel: 'Confirming…',
        enabled: (values) => values.single.isNotEmpty,
        submit: (values) async {
          final response = await _client.post<Map<String, dynamic>>(
            url: regenerate
                ? ApiEndpoints.mfaRegenerateBackupCodes
                : ApiEndpoints.mfaDisable,
            payload: {'password': values.single},
            options: ApiClient.protected,
          );
          if (regenerate) {
            codes = List<String>.from(response['backup_codes'] as List);
          }
        },
      ),
    );
    if (!mounted || changed != true) return;
    if (regenerate) {
      AppSnackbar.success(context, 'New backup codes generated');
      await _showBackupCodes(codes);
    } else {
      setState(() => _status = Future.value(false));
      AppSnackbar.success(context, 'Two-step verification is off');
    }
  }, 'Could not update two-step verification.');

  Future<void> _showBackupCodes(List<String> codes) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('Save these backup codes somewhere safe.'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Each can be used once if you lose your authenticator app. They won't be shown again.",
              ),
              const SizedBox(height: 12),
              SelectableText(codes.join('\n')),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text("I've saved these codes"),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _status,
    builder: (context, snapshot) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (snapshot.hasError)
          TextButton(
            onPressed: () => setState(() => _status = _load()),
            child: const Text(
              'Could not load two-step verification. Try again.',
            ),
          )
        else if (!snapshot.hasData)
          const LinearProgressIndicator()
        else ...[
          SwitchListTile(
            title: const Text('Enable additional sign-in protection'),
            subtitle: const Text(
              'Adds a 6-digit code from an authenticator app to your sign-in, on top of your password.',
            ),
            value: snapshot.data!,
            onChanged: _busy
                ? null
                : (enabled) => enabled ? _enroll() : _manage(regenerate: false),
          ),
          if (snapshot.data!)
            TextButton(
              onPressed: _busy ? null : () => _manage(regenerate: true),
              child: const Text('Regenerate backup codes'),
            ),
        ],
      ],
    ),
  );
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.image);
  final QrImage image;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final pixel = (size.shortestSide / (image.moduleCount + 8)).floorToDouble();
    final start = (size.shortestSide - image.moduleCount * pixel) / 2;
    final ink = Paint()..color = Colors.black;
    for (var row = 0; row < image.moduleCount; row++) {
      for (var column = 0; column < image.moduleCount; column++) {
        if (image.isDark(row, column)) {
          canvas.drawRect(
            Rect.fromLTWH(
              start + column * pixel,
              start + row * pixel,
              pixel,
              pixel,
            ),
            ink,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter oldDelegate) => oldDelegate.image != image;
}
