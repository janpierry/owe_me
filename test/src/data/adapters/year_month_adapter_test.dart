import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/error/exceptions/mapping_exceptions.dart';
import 'package:owe_me/src/data/adapters/year_month_adapter.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

void main() {
  group('toStorage:', () {
    test('It writes YYYY-MM, zero-padded', () {
      expect(YearMonthAdapter.toStorage(YearMonth(2026, 3)), '2026-03');
      expect(YearMonthAdapter.toStorage(YearMonth(2026, 12)), '2026-12');
    });

    test('The stored text sorts in calendar order', () {
      final stored = [
        YearMonth(2027, 1),
        YearMonth(2026, 10),
        YearMonth(2026, 9),
      ].map(YearMonthAdapter.toStorage).toList()..sort();

      expect(stored, ['2026-09', '2026-10', '2027-01']);
    });
  });

  group('fromStorage:', () {
    test('It reads YYYY-MM back', () {
      expect(YearMonthAdapter.fromStorage('2026-03'), YearMonth(2026, 3));
    });

    test('It round-trips', () {
      final period = YearMonth(2028, 2);

      expect(
        YearMonthAdapter.fromStorage(YearMonthAdapter.toStorage(period)),
        period,
      );
    });

    test('It rejects text in another format', () {
      for (final value in ['2026-3', '202603', '2026-03-01', 'march', '']) {
        expect(
          () => YearMonthAdapter.fromStorage(value),
          throwsA(isA<DataIntegrityException>()),
          reason: value,
        );
      }
    });

    test('It rejects a month out of range', () {
      expect(
        () => YearMonthAdapter.fromStorage('2026-00'),
        throwsA(isA<DataIntegrityException>()),
      );
      expect(
        () => YearMonthAdapter.fromStorage('2026-13'),
        throwsA(isA<DataIntegrityException>()),
      );
    });
  });
}
