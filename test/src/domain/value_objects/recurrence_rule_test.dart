import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/validation/failures/recurrence_validation_failures.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

void main() {
  RecurrenceRule buildRule({
    DateTime? startDate,
    int dayOfMonth = 10,
    int? occurrences,
  }) {
    return RecurrenceRule.create(
      startDate: startDate ?? DateTime(2026, 10, dayOfMonth),
      dayOfMonth: dayOfMonth,
      occurrences: occurrences,
    ).asRight();
  }

  group('create:', () {
    test('When the values are valid, it returns a rule', () {
      final rule = buildRule(occurrences: 10);

      expect(rule.dayOfMonth, 10);
      expect(rule.occurrences, 10);
    });

    test('It drops the time from the start date', () {
      final rule = RecurrenceRule.create(
        startDate: DateTime(2026, 10, 10, 14, 35),
        dayOfMonth: 10,
        occurrences: null,
      ).asRight();

      expect(rule.startDate, DateTime(2026, 10, 10));
    });

    test('When the day is out of range, it fails', () {
      final result = RecurrenceRule.create(
        startDate: DateTime(2026, 10, 10),
        dayOfMonth: 32,
        occurrences: null,
      );

      expect(result.asLeft(), isA<RecurrenceDayOfMonthOutOfRangeFailure>());
    });

    test('When occurrences is below 2, it fails', () {
      final result = RecurrenceRule.create(
        startDate: DateTime(2026, 10, 10),
        dayOfMonth: 10,
        occurrences: 1,
      );

      expect(result.asLeft(), isA<RecurrenceOccurrencesBelowMinimumFailure>());
    });
  });

  group('dateFor:', () {
    test('When the month has the day, it uses the day', () {
      final rule = buildRule(dayOfMonth: 10);

      expect(rule.dateFor(YearMonth(2026, 11)), DateTime(2026, 11, 10));
      expect(rule.dateFor(YearMonth(2027, 2)), DateTime(2027, 2, 10));
    });

    test('Day 31 falls on the 28th of February in a common year', () {
      final rule = buildRule(startDate: DateTime(2027, 1, 31), dayOfMonth: 31);

      expect(rule.dateFor(YearMonth(2027, 2)), DateTime(2027, 2, 28));
    });

    test('Day 31 falls on the 29th of February in a leap year', () {
      final rule = buildRule(startDate: DateTime(2028, 1, 31), dayOfMonth: 31);

      expect(rule.dateFor(YearMonth(2028, 2)), DateTime(2028, 2, 29));
    });

    test('Day 29 falls on the 28th only in a common-year February', () {
      final rule = buildRule(startDate: DateTime(2027, 1, 29), dayOfMonth: 29);

      expect(rule.dateFor(YearMonth(2027, 2)), DateTime(2027, 2, 28));
      expect(rule.dateFor(YearMonth(2028, 2)), DateTime(2028, 2, 29));
    });

    test('Day 31 goes 31 -> 30 -> 31 across March, April and May', () {
      final rule = buildRule(startDate: DateTime(2027, 3, 31), dayOfMonth: 31);

      expect(rule.dateFor(YearMonth(2027, 3)), DateTime(2027, 3, 31));
      expect(rule.dateFor(YearMonth(2027, 4)), DateTime(2027, 4, 30));
      expect(rule.dateFor(YearMonth(2027, 5)), DateTime(2027, 5, 31));
    });

    test(
      'Day 31 returns to 31 in March after February, never sticking at 28',
      () {
        final rule = buildRule(
          startDate: DateTime(2027, 1, 31),
          dayOfMonth: 31,
        );

        final dates = [
          for (var month = 1; month <= 4; month++)
            rule.dateFor(YearMonth(2027, month)),
        ];

        expect(dates, [
          DateTime(2027, 1, 31),
          DateTime(2027, 2, 28),
          DateTime(2027, 3, 31),
          DateTime(2027, 4, 30),
        ]);
      },
    );

    test('The dates have no time', () {
      final date = buildRule().dateFor(YearMonth(2026, 11));

      expect(date.hour, 0);
      expect(date.minute, 0);
    });
  });

  group('periods:', () {
    test('startPeriod is the month of the start date', () {
      expect(buildRule().startPeriod, YearMonth(2026, 10));
    });

    test('With no end, there is no last period', () {
      expect(buildRule(occurrences: null).lastPeriod, isNull);
    });

    test(
      'With N occurrences, the last period is N - 1 months after the start',
      () {
        expect(buildRule(occurrences: 10).lastPeriod, YearMonth(2027, 7));
        expect(buildRule(occurrences: 2).lastPeriod, YearMonth(2026, 11));
      },
    );

    test('covers the months from the start through the last period', () {
      final rule = buildRule(occurrences: 3);

      expect(rule.covers(YearMonth(2026, 9)), isFalse);
      expect(rule.covers(YearMonth(2026, 10)), isTrue);
      expect(rule.covers(YearMonth(2026, 12)), isTrue);
      expect(rule.covers(YearMonth(2027, 1)), isFalse);
    });

    test('With no end, covers every month from the start on', () {
      final rule = buildRule(occurrences: null);

      expect(rule.covers(YearMonth(2026, 9)), isFalse);
      expect(rule.covers(YearMonth(2036, 10)), isTrue);
    });
  });

  group('copyWith:', () {
    test('It changes the day and the limit and keeps the start date', () {
      final rule = buildRule(occurrences: 10);

      final changed = rule.copyWith(dayOfMonth: 20, occurrences: 4).asRight();

      expect(changed.dayOfMonth, 20);
      expect(changed.occurrences, 4);
      expect(changed.startDate, rule.startDate);
    });

    test('removeOccurrences turns it into a recurrence with no end', () {
      final changed = buildRule(occurrences: 10)
          .copyWith(removeOccurrences: true)
          .asRight();

      expect(changed.occurrences, isNull);
    });

    test('It re-validates the new values', () {
      final result = buildRule().copyWith(dayOfMonth: 0);

      expect(result.asLeft(), isA<RecurrenceDayOfMonthOutOfRangeFailure>());
    });
  });

  test('Two rules with the same values are equal', () {
    expect(buildRule(occurrences: 3), equals(buildRule(occurrences: 3)));
    expect(buildRule(occurrences: 3), isNot(equals(buildRule(occurrences: 4))));
  });
}
