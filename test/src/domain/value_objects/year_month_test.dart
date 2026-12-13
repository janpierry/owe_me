import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

void main() {
  group('construction:', () {
    test('When the month is in range, it keeps year and month', () {
      final period = YearMonth(2026, 3);

      expect(period.year, 2026);
      expect(period.month, 3);
    });

    test('When the month is past December, it carries into the next year', () {
      expect(YearMonth(2026, 13), YearMonth(2027, 1));
      expect(YearMonth(2026, 25), YearMonth(2028, 1));
    });

    test('When the month is 0 or negative, it borrows from the year', () {
      expect(YearMonth(2026, 0), YearMonth(2025, 12));
      expect(YearMonth(2026, -11), YearMonth(2025, 1));
      expect(YearMonth(2026, -12), YearMonth(2024, 12));
    });

    test('fromDate drops the day and the time', () {
      expect(
        YearMonth.fromDate(DateTime(2026, 2, 28, 23, 59)),
        YearMonth(2026, 2),
      );
    });
  });

  group('arithmetic:', () {
    test('next goes to the following month, across a year end', () {
      expect(YearMonth(2026, 11).next, YearMonth(2026, 12));
      expect(YearMonth(2026, 12).next, YearMonth(2027, 1));
    });

    test('plusMonths moves forward and back across years', () {
      expect(YearMonth(2026, 10).plusMonths(9), YearMonth(2027, 7));
      expect(YearMonth(2026, 2).plusMonths(-3), YearMonth(2025, 11));
      expect(YearMonth(2026, 2).plusMonths(0), YearMonth(2026, 2));
    });

    test('monthsSince counts the months between two periods', () {
      expect(YearMonth(2027, 1).monthsSince(YearMonth(2026, 10)), 3);
      expect(YearMonth(2026, 10).monthsSince(YearMonth(2027, 1)), -3);
      expect(YearMonth(2026, 10).monthsSince(YearMonth(2026, 10)), 0);
    });
  });

  group('daysInMonth:', () {
    test('February has 28 days in a common year and 29 in a leap year', () {
      expect(YearMonth(2026, 2).daysInMonth, 28);
      expect(YearMonth(2028, 2).daysInMonth, 29);
    });

    test('Century years are leap only when divisible by 400', () {
      expect(YearMonth(2100, 2).daysInMonth, 28);
      expect(YearMonth(2000, 2).daysInMonth, 29);
    });

    test('30- and 31-day months', () {
      expect(YearMonth(2026, 4).daysInMonth, 30);
      expect(YearMonth(2026, 12).daysInMonth, 31);
      expect(YearMonth(2026, 1).daysInMonth, 31);
    });
  });

  group('ordering:', () {
    final march = YearMonth(2026, 3);
    final april = YearMonth(2026, 4);
    final nextMarch = YearMonth(2027, 3);

    test('Operators compare by calendar order', () {
      expect(march < april, isTrue);
      expect(april < nextMarch, isTrue);
      expect(april > march, isTrue);
      expect(march <= YearMonth(2026, 3), isTrue);
      expect(march >= YearMonth(2026, 3), isTrue);
      expect(nextMarch <= april, isFalse);
    });

    test('compareTo sorts periods chronologically', () {
      final periods = [nextMarch, march, april]..sort();

      expect(periods, [march, april, nextMarch]);
    });
  });

  test('Two YearMonths with the same year and month are equal', () {
    expect(YearMonth(2026, 3), equals(YearMonth(2026, 3)));
    expect(YearMonth(2026, 3), isNot(equals(YearMonth(2027, 3))));
  });

  test('toString is YYYY-MM', () {
    expect(YearMonth(2026, 3).toString(), '2026-03');
  });
}
