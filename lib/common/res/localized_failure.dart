import 'package:flutter/widgets.dart';
import 'package:my_wellness/common/res/l10n.dart';
import 'package:my_wellness/core/errors/failures.dart';

String localizedFailure(
  BuildContext context,
  Failure failure, {
  String fallbackKey = 'localizedErrors.unexpected',
  String unauthorizedKey = 'localizedErrors.session',
}) => switch (failure) {
  ValidationFailure(:final error) when error.trim().isNotEmpty => error,
  NetworkFailure() => AppLocalizations.t(context, 'localizedErrors.network'),
  UnauthorizedFailure() => AppLocalizations.t(context, unauthorizedKey),
  _ => AppLocalizations.t(context, fallbackKey),
};
