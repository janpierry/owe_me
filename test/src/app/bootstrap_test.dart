import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:owe_me/src/app/bootstrap.dart';
import 'package:owe_me/src/core/presentation/date_formats.dart';

void main() {
  group('initializeIntlLocale', () {
    // Each test file runs in its own isolate, so this global setting doesn't
    // leak into other tests.
    setUpAll(initializeIntlLocale);

    test('makes pt_BR the default locale', () {
      expect(Intl.defaultLocale, 'pt_BR');
    });

    test('makes DateFormats write month names in pt-BR', () {
      expect(
        DateFormats.ddMMMyyyy.format(DateTime(2025, 6, 12)),
        '12 jun. 2025',
      );
    });
  });
}
