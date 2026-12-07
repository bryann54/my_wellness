import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_wellness/common/res/l10n.dart';

void main() {
  testWidgets('missing translations never display the resource key', (
    tester,
  ) async {
    final locale = AppLocalizations(const Locale('sw'));
    await tester.runAsync(locale.load);
    expect(locale.translate('auth.logoutsub'), isEmpty);
  });

  test('booking cards have a localized referral action', () {
    for (final locale in ['assets/lang/en.json', 'assets/lang/sw.json']) {
      expect(
        _readLocale(locale)['bookings']['detail']['openReferral'],
        isA<String>().having((value) => value.trim(), 'text', isNotEmpty),
      );
    }
  });

  test('English and Swahili expose the same localization keys', () {
    final english = _readLocale('assets/lang/en.json');
    final swahili = _readLocale('assets/lang/sw.json');

    expect(_leafKeys(swahili), _leafKeys(english));
    expect(
      _leafValues(swahili).where((value) => value.trim().isEmpty),
      isEmpty,
      reason: 'Localized UI strings must not be blank.',
    );
  });

  test('direct UI localization lookups reference known keys', () {
    final keys = _leafKeys(_readLocale('assets/lang/en.json'));
    final lookup = RegExp(
      r"""AppLocalizations\.(?:getString|t)\(\s*\w+,\s*['"]([\w.]+)['"]""",
    );
    final missing = <String>[];
    for (final file in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      for (final match in lookup.allMatches(file.readAsStringSync())) {
        final key = match.group(1);
        if (!keys.contains(key)) missing.add('${file.path}: $key');
      }
    }
    expect(missing, isEmpty);
  });

  test('new auth contract copy exists in both supported locales', () {
    for (final locale in ['assets/lang/en.json', 'assets/lang/sw.json']) {
      final auth = _readLocale(locale)['auth'] as Map<String, dynamic>;

      expect(
        auth['identityConsent'],
        isA<String>().having((v) => v.trim(), 'text', isNotEmpty),
      );
      expect(
        auth['passcodeSixDigits'],
        isA<String>().having((v) => v.trim(), 'text', isNotEmpty),
      );
      expect(
        auth['sixDigitPasscode'],
        isA<String>().having((v) => v.trim(), 'text', isNotEmpty),
      );
      expect(
        auth['confirmPasscode'],
        isA<String>().having((v) => v.trim(), 'text', isNotEmpty),
      );
      expect(auth['resetCodeSent'], contains('{identifier}'));
      expect(
        auth['resetPasscodeDescription'],
        isA<String>().having((v) => v.trim(), 'text', isNotEmpty),
      );
    }
  });
}

Map<String, dynamic> _readLocale(String path) {
  final decoded = jsonDecode(File(path).readAsStringSync());
  return decoded as Map<String, dynamic>;
}

Set<String> _leafKeys(Map<String, dynamic> source, [String prefix = '']) {
  final keys = <String>{};
  for (final entry in source.entries) {
    final key = prefix.isEmpty ? entry.key : '$prefix.${entry.key}';
    final value = entry.value;
    if (value is Map<String, dynamic>) {
      keys.addAll(_leafKeys(value, key));
    } else {
      keys.add(key);
    }
  }
  return keys;
}

Iterable<String> _leafValues(Map<String, dynamic> source) sync* {
  for (final value in source.values) {
    if (value is Map<String, dynamic>) {
      yield* _leafValues(value);
    } else if (value is String) {
      yield value;
    }
  }
}
