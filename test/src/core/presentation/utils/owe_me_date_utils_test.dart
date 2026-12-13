import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/app/bootstrap.dart';
import 'package:owe_me/src/core/presentation/utils/owe_me_date_utils.dart';

void main() {
  group('AppDateUtils.getFormattedDate', () {
    test('returns correctly formatted date with two-digit day and month', () {
      final date = DateTime(2025, 1, 2); // Jan 2, 2025
      final formatted = OweMeDateUtils.getFormattedDate(date);

      expect(formatted, '02/01/2025');
    });

    test('works with double-digit day and month', () {
      final date = DateTime(2025, 12, 25); // Dec 25, 2025
      final formatted = OweMeDateUtils.getFormattedDate(date);

      expect(formatted, '25/12/2025');
    });
  });

  group('OweMeDateUtils.shortDate', () {
    // The app formats dates in pt-BR. Each test file runs in its own isolate,
    // so this doesn't leak into other tests.
    setUpAll(initializeIntlLocale);

    final today = DateTime(2026, 12, 13);

    test('writes a day of this year as weekday, day and month '
        '(EditarOcorrencia)', () {
      expect(
        OweMeDateUtils.shortDate(DateTime(2026, 12, 10), today: today),
        'Qui, 10 de dez.',
      );
    });

    test('ignores the time of day', () {
      expect(
        OweMeDateUtils.shortDate(DateTime(2026, 3, 2, 23, 59), today: today),
        'Seg, 2 de mar.',
      );
    });

    test('adds the year to a day of another year', () {
      expect(
        OweMeDateUtils.shortDate(DateTime(2025, 1, 10), today: today),
        'Sex, 10 de jan. de 2025',
      );
    });
  });
}
