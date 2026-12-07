import 'package:my_wellness/common/res/l10n.dart';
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
        title: AppLocalizations.t(context, 'twoStep.confirmTitle'),
        description: AppLocalizations.t(context, 'twoStep.scan'),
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
        fields: [AppLocalizations.t(context, 'twoStep.code')],
        actionLabel: AppLocalizations.t(context, 'twoStep.confirmOn'),
        busyLabel: AppLocalizations.t(context, 'twoStep.confirming'),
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
    AppSnackbar.success(
      context,
      AppLocalizations.t(context, 'twoStep.enabled'),
    );
    await _showBackupCodes(codes);
  }, AppLocalizations.t(context, 'twoStep.enableError'));

  Future<void> _manage({required bool regenerate}) => _run(() async {
    List<String> codes = [];
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AccountInputDialog(
        title: regenerate
            ? AppLocalizations.t(context, 'twoStep.regenerate')
            : AppLocalizations.t(context, 'twoStep.turnOff'),
        description: regenerate
            ? AppLocalizations.t(context, 'twoStep.passwordRegenerate')
            : AppLocalizations.t(context, 'twoStep.passwordTurnOff'),
        fields: [AppLocalizations.t(context, 'twoStep.currentPassword')],
        obscuredFields: const {0},
        actionLabel: AppLocalizations.t(context, 'twoStep.confirm'),
        busyLabel: AppLocalizations.t(context, 'twoStep.confirming'),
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
      AppSnackbar.success(
        context,
        AppLocalizations.t(context, 'twoStep.newCodes'),
      );
      await _showBackupCodes(codes);
    } else {
      setState(() => _status = Future.value(false));
      AppSnackbar.success(
        context,
        AppLocalizations.t(context, 'twoStep.disabled'),
      );
    }
  }, AppLocalizations.t(context, 'twoStep.updateError'));

  Future<void> _showBackupCodes(List<String> codes) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => PopScope(
      canPop: false,
      child: AlertDialog(
        title: Text(AppLocalizations.t(context, 'twoStep.saveCodes')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(AppLocalizations.t(context, 'twoStep.saveCodesInfo')),
              const SizedBox(height: 12),
              SelectableText(codes.join('\n')),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLocalizations.t(context, 'twoStep.savedCodes')),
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
            child: Text(AppLocalizations.t(context, 'twoStep.loadError')),
          )
        else if (!snapshot.hasData)
          const LinearProgressIndicator()
        else ...[
          SwitchListTile(
            title: Text(AppLocalizations.t(context, 'twoStep.enable')),
            subtitle: Text(AppLocalizations.t(context, 'twoStep.enableInfo')),
            value: snapshot.data!,
            onChanged: _busy
                ? null
                : (enabled) => enabled ? _enroll() : _manage(regenerate: false),
          ),
          if (snapshot.data!)
            TextButton(
              onPressed: _busy ? null : () => _manage(regenerate: true),
              child: Text(AppLocalizations.t(context, 'twoStep.regenerate')),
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
