import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/domain/validation/failures/recurrence_validation_failures.dart';
import 'package:owe_me/src/domain/validation/rules/recurrence_rules.dart';

void main() {
  group('validate:', () {
    test(
      'When the day is between 1 and 31 and there is no end, it is valid',
      () {
        expect(
          RecurrenceRules.validate(dayOfMonth: 1, occurrences: null),
          isNull,
        );
        expect(
          RecurrenceRules.validate(dayOfMonth: 31, occurrences: null),
          isNull,
        );
      },
    );

    test('When the day is below 1, it fails', () {
      expect(
        RecurrenceRules.validate(dayOfMonth: 0, occurrences: null),
        isA<RecurrenceDayOfMonthOutOfRangeFailure>(),
      );
    });

    test('When the day is above 31, it fails', () {
      expect(
        RecurrenceRules.validate(dayOfMonth: 32, occurrences: null),
        isA<RecurrenceDayOfMonthOutOfRangeFailure>(),
      );
    });

    test('When occurrences is the minimum (2) or more, it is valid', () {
      expect(RecurrenceRules.validate(dayOfMonth: 10, occurrences: 2), isNull);
      expect(
        RecurrenceRules.validate(dayOfMonth: 10, occurrences: 120),
        isNull,
      );
    });

    test('When occurrences is below 2, it fails', () {
      expect(
        RecurrenceRules.validate(dayOfMonth: 10, occurrences: 1),
        isA<RecurrenceOccurrencesBelowMinimumFailure>(),
      );
      expect(
        RecurrenceRules.validate(dayOfMonth: 10, occurrences: 0),
        isA<RecurrenceOccurrencesBelowMinimumFailure>(),
      );
    });
  });

  group('validateStartDate:', () {
    final today = DateTime(2026, 12, 13, 9, 30);

    test('When the start is today, at any time of day, it is valid', () {
      expect(
        RecurrenceRules.validateStartDate(
          startDate: DateTime(2026, 12, 13, 23, 59),
          today: today,
        ),
        isNull,
      );
    });

    test('When the start is in the past, it is valid', () {
      expect(
        RecurrenceRules.validateStartDate(
          startDate: DateTime(2026, 10, 10),
          today: today,
        ),
        isNull,
      );
    });

    test('When the start is in the future, it fails', () {
      expect(
        RecurrenceRules.validateStartDate(
          startDate: DateTime(2026, 12, 14),
          today: today,
        ),
        isA<RecurrenceStartDateInFutureFailure>(),
      );
    });
  });
}
