import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/failures/recurring_owe_record_failures.dart';
import 'package:owe_me/src/domain/validation/failures/description_validation_failures.dart';
import 'package:owe_me/src/domain/validation/failures/recurrence_validation_failures.dart';
import 'package:owe_me/src/domain/validation/rules/description_rules.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

void main() {
  final amount = RecordAmount.create(const Money(cents: 1500)).asRight();

  RecurrenceRule buildRule({
    DateTime? startDate,
    int? dayOfMonth,
    int? occurrences,
  }) {
    final start = startDate ?? DateTime(2026, 10, 10);
    return RecurrenceRule.create(
      startDate: start,
      dayOfMonth: dayOfMonth ?? start.day,
      occurrences: occurrences,
    ).asRight();
  }

  RecurringOweRecord buildRecurrence({
    int? id = 1,
    OweType oweType = OweType.debt,
    String? description = 'Streaming',
    RecurrenceRule? rule,
    YearMonth? lastGeneratedPeriod,
    DateTime? endedAt,
  }) {
    return RecurringOweRecord.create(
      id: id,
      debtorId: 3,
      oweType: oweType,
      amount: amount,
      description: description,
      rule: rule ?? buildRule(),
      lastGeneratedPeriod: lastGeneratedPeriod,
      endedAt: endedAt,
    ).asRight();
  }

  group('create:', () {
    test('When the description is valid, it returns a recurrence', () {
      final recurrence = buildRecurrence();

      expect(recurrence.description, 'Streaming');
      expect(recurrence.debtorId, 3);
    });

    test('When the description is null, it returns a recurrence', () {
      expect(buildRecurrence(description: null).description, isNull);
    });

    test('When the description exceeds the limit, it fails with the rule failure as cause', () {
      final result = RecurringOweRecord.create(
        id: 1,
        debtorId: 3,
        oweType: OweType.debt,
        amount: amount,
        description: 'a' * (DescriptionRules.maxLength + 1),
        rule: buildRule(),
      );

      expect(result.asLeft(), isA<RecurringOweRecordValidationFailure>());
      expect(result.asLeft().cause, isA<DescriptionExceedsLimitFailure>());
    });

    test('It drops the time from endedAt', () {
      final recurrence = buildRecurrence(endedAt: DateTime(2026, 12, 13, 18));

      expect(recurrence.endedAt, DateTime(2026, 12, 13));
    });
  });

  group('startingWith:', () {
    OweRecord buildFirstRecord({DateTime? date, OweType? oweType}) {
      return OweRecord.create(
        id: null,
        amount: amount,
        date: date ?? DateTime(2026, 12, 12, 15, 40),
        description: 'Geladeira',
        oweType: oweType ?? OweType.debt,
      ).asRight();
    }

    test('It repeats the record on its day, from its date', () {
      final recurrence = RecurringOweRecord.startingWith(
        firstRecord: buildFirstRecord(),
        debtorId: 3,
        occurrences: 10,
      ).asRight();

      expect(recurrence.id, isNull);
      expect(recurrence.debtorId, 3);
      expect(recurrence.oweType, OweType.debt);
      expect(recurrence.amount, amount);
      expect(recurrence.description, 'Geladeira');
      expect(recurrence.rule.startDate, DateTime(2026, 12, 12));
      expect(recurrence.rule.dayOfMonth, 12);
      expect(recurrence.rule.occurrences, 10);
      expect(recurrence.lastGeneratedPeriod, isNull);
      expect(recurrence.endedAt, isNull);
    });

    test('A credit stays a credit', () {
      final recurrence = RecurringOweRecord.startingWith(
        firstRecord: buildFirstRecord(oweType: OweType.credit),
        debtorId: 3,
        occurrences: null,
      ).asRight();

      expect(recurrence.oweType, OweType.credit);
    });

    test(
      'When occurrences is invalid, it fails with the rule failure as cause',
      () {
        final result = RecurringOweRecord.startingWith(
          firstRecord: buildFirstRecord(),
          debtorId: 3,
          occurrences: 1,
        );

        expect(result.asLeft(), isA<RecurringOweRecordValidationFailure>());
        expect(
          result.asLeft().cause,
          isA<RecurrenceOccurrencesBelowMinimumFailure>(),
        );
      },
    );
  });

  group('duePeriods:', () {
    test('A new recurrence started today is due for this month', () {
      final recurrence = buildRecurrence(
        rule: buildRule(startDate: DateTime(2026, 12, 13)),
      );

      expect(recurrence.duePeriods(DateTime(2026, 12, 13, 8)), [
        YearMonth(2026, 12),
      ]);
    });

    test('Catch-up: it is due for every missed month up to today', () {
      final recurrence = buildRecurrence(
        rule: buildRule(startDate: DateTime(2026, 7, 10)),
        lastGeneratedPeriod: YearMonth(2026, 8),
      );

      expect(recurrence.duePeriods(DateTime(2026, 12, 13)), [
        YearMonth(2026, 9),
        YearMonth(2026, 10),
        YearMonth(2026, 11),
        YearMonth(2026, 12),
      ]);
    });

    test('Catch-up crosses into a new year', () {
      final recurrence = buildRecurrence(
        rule: buildRule(startDate: DateTime(2026, 10, 10)),
        lastGeneratedPeriod: YearMonth(2026, 11),
      );

      expect(recurrence.duePeriods(DateTime(2027, 2, 10)), [
        YearMonth(2026, 12),
        YearMonth(2027, 1),
        YearMonth(2027, 2),
      ]);
    });

    test('A start date in the past is due for every month since', () {
      final recurrence = buildRecurrence(
        rule: buildRule(startDate: DateTime(2026, 10, 10)),
      );

      expect(recurrence.duePeriods(DateTime(2026, 12, 13)), [
        YearMonth(2026, 10),
        YearMonth(2026, 11),
        YearMonth(2026, 12),
      ]);
    });

    test("This month isn't due before its day", () {
      final recurrence = buildRecurrence(
        rule: buildRule(startDate: DateTime(2026, 10, 15)),
        lastGeneratedPeriod: YearMonth(2026, 11),
      );

      expect(recurrence.duePeriods(DateTime(2026, 12, 14, 23, 59)), isEmpty);
      expect(recurrence.duePeriods(DateTime(2026, 12, 15)), [
        YearMonth(2026, 12),
      ]);
    });

    test('Day 31 is due on the last day of a short month', () {
      final recurrence = buildRecurrence(
        rule: buildRule(startDate: DateTime(2027, 1, 31)),
        lastGeneratedPeriod: YearMonth(2027, 1),
      );

      expect(recurrence.duePeriods(DateTime(2027, 2, 27)), isEmpty);
      expect(recurrence.duePeriods(DateTime(2027, 2, 28)), [
        YearMonth(2027, 2),
      ]);
    });

    test('With the cursor at this month, nothing is due (idempotent)', () {
      final recurrence = buildRecurrence(
        rule: buildRule(startDate: DateTime(2026, 10, 10)),
        lastGeneratedPeriod: YearMonth(2026, 12),
      );

      expect(recurrence.duePeriods(DateTime(2026, 12, 31)), isEmpty);
    });

    test('Occurrences limit: it stops at the last period', () {
      final recurrence = buildRecurrence(
        rule: buildRule(startDate: DateTime(2026, 10, 10), occurrences: 2),
      );

      expect(recurrence.duePeriods(DateTime(2027, 3, 1)), [
        YearMonth(2026, 10),
        YearMonth(2026, 11),
      ]);
    });

    test('Occurrences limit: nothing is due once it was reached', () {
      final recurrence = buildRecurrence(
        rule: buildRule(startDate: DateTime(2026, 10, 10), occurrences: 2),
        lastGeneratedPeriod: YearMonth(2026, 11),
      );

      expect(recurrence.duePeriods(DateTime(2027, 3, 1)), isEmpty);
    });

    test('An ended recurrence is never due', () {
      final recurrence = buildRecurrence(
        rule: buildRule(startDate: DateTime(2026, 10, 10)),
        lastGeneratedPeriod: YearMonth(2026, 10),
        endedAt: DateTime(2026, 11, 2),
      );

      expect(recurrence.duePeriods(DateTime(2027, 3, 1)), isEmpty);
    });

    test('When the clock moved back before the start, nothing is due', () {
      final recurrence = buildRecurrence(
        rule: buildRule(startDate: DateTime(2026, 12, 10)),
      );

      expect(recurrence.duePeriods(DateTime(2026, 11, 20)), isEmpty);
    });
  });

  group('generateDue:', () {
    test('It builds one linked record per due month, on the rule dates', () {
      final recurrence = buildRecurrence(
        id: 7,
        rule: buildRule(startDate: DateTime(2027, 1, 31)),
      );

      final generation = recurrence
          .generateDue(DateTime(2027, 5, 31))
          .asRight();

      expect(generation.records.map((record) => record.date), [
        DateTime(2027, 1, 31),
        DateTime(2027, 2, 28),
        DateTime(2027, 3, 31),
        DateTime(2027, 4, 30),
        DateTime(2027, 5, 31),
      ]);
      for (final record in generation.records) {
        expect(record.id, isNull);
        expect(record.recurrenceId, 7);
        expect(record.amount, amount);
        expect(record.description, 'Streaming');
        expect(record.oweType, OweType.debt);
      }
      expect(generation.records.map((record) => record.recurrencePeriod), [
        YearMonth(2027, 1),
        YearMonth(2027, 2),
        YearMonth(2027, 3),
        YearMonth(2027, 4),
        YearMonth(2027, 5),
      ]);
    });

    test('It moves the cursor to the last created month', () {
      final recurrence = buildRecurrence(
        rule: buildRule(startDate: DateTime(2026, 10, 10)),
        lastGeneratedPeriod: YearMonth(2026, 10),
      );

      final generation = recurrence
          .generateDue(DateTime(2026, 12, 13))
          .asRight();

      expect(generation.recurrence.lastGeneratedPeriod, YearMonth(2026, 12));
      expect(generation.recurrence.id, recurrence.id);
      expect(generation.recurrence.rule, recurrence.rule);
    });

    test('Running it again on the result creates nothing (idempotent)', () {
      final today = DateTime(2026, 12, 13);
      final first = buildRecurrence(
        rule: buildRule(startDate: DateTime(2026, 10, 10)),
      ).generateDue(today).asRight();

      final second = first.recurrence.generateDue(today).asRight();

      expect(first.records, hasLength(3));
      expect(second.records, isEmpty);
      expect(second.recurrence, first.recurrence);
    });

    test('With nothing due, it returns no records and the same recurrence', () {
      final recurrence = buildRecurrence(
        lastGeneratedPeriod: YearMonth(2026, 12),
      );

      final generation = recurrence
          .generateDue(DateTime(2026, 12, 13))
          .asRight();

      expect(generation.records, isEmpty);
      expect(generation.recurrence, recurrence);
    });

    test('Records of an unsaved recurrence have no recurrence id yet', () {
      final recurrence = buildRecurrence(
        id: null,
        rule: buildRule(startDate: DateTime(2026, 12, 13)),
      );

      final generation = recurrence
          .generateDue(DateTime(2026, 12, 13))
          .asRight();

      expect(generation.records.single.recurrenceId, isNull);
      expect(generation.records.single.recurrencePeriod, YearMonth(2026, 12));
    });
  });

  group('status:', () {
    test('A new recurrence is active, with nothing created yet', () {
      final recurrence = buildRecurrence();

      expect(recurrence.isActive, isTrue);
      expect(recurrence.hasEnded, isFalse);
      expect(recurrence.hasReachedLimit, isFalse);
      expect(recurrence.nextPeriod, YearMonth(2026, 10));
      expect(recurrence.generatedCount, 0);
    });

    test('After some months, the next period follows the cursor', () {
      final recurrence = buildRecurrence(
        lastGeneratedPeriod: YearMonth(2026, 12),
      );

      expect(recurrence.nextPeriod, YearMonth(2027, 1));
      expect(recurrence.generatedCount, 3);
    });

    test('Reaching the limit makes it inactive, with no next period', () {
      final recurrence = buildRecurrence(
        rule: buildRule(occurrences: 2),
        lastGeneratedPeriod: YearMonth(2026, 11),
      );

      expect(recurrence.hasReachedLimit, isTrue);
      expect(recurrence.isActive, isFalse);
      expect(recurrence.nextPeriod, isNull);
      expect(recurrence.generatedCount, 2);
    });

    test('Ending makes it inactive, with no next period', () {
      final recurrence = buildRecurrence(endedAt: DateTime(2026, 11, 2));

      expect(recurrence.hasEnded, isTrue);
      expect(recurrence.isActive, isFalse);
      expect(recurrence.nextPeriod, isNull);
    });
  });

  group('edit:', () {
    final newAmount = RecordAmount.create(const Money(cents: 1800)).asRight();

    test(
      'It changes the terms and keeps the start, the cursor and the type',
      () {
        final recurrence = buildRecurrence(
          rule: buildRule(occurrences: 10),
          lastGeneratedPeriod: YearMonth(2026, 12),
        );

        final edited = recurrence
            .edit(
              amount: newAmount,
              description: 'Streaming família',
              dayOfMonth: 20,
              occurrences: 12,
            )
            .asRight();

        expect(edited.amount, newAmount);
        expect(edited.description, 'Streaming família');
        expect(edited.rule.dayOfMonth, 20);
        expect(edited.rule.occurrences, 12);
        expect(edited.rule.startDate, recurrence.rule.startDate);
        expect(edited.lastGeneratedPeriod, YearMonth(2026, 12));
        expect(edited.id, recurrence.id);
        expect(edited.debtorId, recurrence.debtorId);
        expect(edited.oweType, recurrence.oweType);
      },
    );

    test('Only the months not created yet use the new terms', () {
      final recurrence = buildRecurrence(
        lastGeneratedPeriod: YearMonth(2026, 12),
      );

      final edited = recurrence
          .edit(
            amount: newAmount,
            description: 'Streaming',
            dayOfMonth: 20,
            occurrences: null,
          )
          .asRight();
      final generation = edited.generateDue(DateTime(2027, 2, 20)).asRight();

      expect(generation.records.map((record) => record.date), [
        DateTime(2027, 1, 20),
        DateTime(2027, 2, 20),
      ]);
      expect(
        generation.records.map((record) => record.amount),
        everyElement(newAmount),
      );
    });

    test('It can clear the description and the limit', () {
      final recurrence = buildRecurrence(rule: buildRule(occurrences: 10));

      final edited = recurrence
          .edit(
            amount: amount,
            description: null,
            dayOfMonth: 10,
            occurrences: null,
          )
          .asRight();

      expect(edited.description, isNull);
      expect(edited.rule.occurrences, isNull);
    });

    test('A limit below what was created ends it right away', () {
      final recurrence = buildRecurrence(
        rule: buildRule(occurrences: 10),
        lastGeneratedPeriod: YearMonth(2027, 1),
      );

      final edited = recurrence
          .edit(
            amount: amount,
            description: 'Streaming',
            dayOfMonth: 10,
            occurrences: 2,
          )
          .asRight();

      expect(edited.isActive, isFalse);
      expect(edited.duePeriods(DateTime(2027, 6, 1)), isEmpty);
    });

    test('Invalid terms fail with the rule failure as cause', () {
      final result = buildRecurrence().edit(
        amount: amount,
        description: 'Streaming',
        dayOfMonth: 32,
        occurrences: null,
      );

      expect(result.asLeft(), isA<RecurringOweRecordValidationFailure>());
      expect(
        result.asLeft().cause,
        isA<RecurrenceDayOfMonthOutOfRangeFailure>(),
      );
    });

    test('An ended recurrence cannot be edited', () {
      final result = buildRecurrence(endedAt: DateTime(2026, 11, 2)).edit(
        amount: amount,
        description: 'Streaming',
        dayOfMonth: 10,
        occurrences: null,
      );

      expect(result.asLeft(), isA<RecurringOweRecordAlreadyEndedFailure>());
    });
  });

  group('end:', () {
    test('It sets the end date to today, with no time', () {
      final ended = buildRecurrence()
          .end(DateTime(2026, 12, 13, 18, 5))
          .asRight();

      expect(ended.endedAt, DateTime(2026, 12, 13));
      expect(ended.hasEnded, isTrue);
    });

    test('It keeps everything else', () {
      final recurrence = buildRecurrence(
        lastGeneratedPeriod: YearMonth(2026, 12),
      );

      final ended = recurrence.end(DateTime(2026, 12, 13)).asRight();

      expect(ended.lastGeneratedPeriod, recurrence.lastGeneratedPeriod);
      expect(ended.rule, recurrence.rule);
      expect(ended.amount, recurrence.amount);
    });

    test('An ended recurrence cannot be ended again', () {
      final result = buildRecurrence(endedAt: DateTime(2026, 11, 2))
          .end(DateTime(2026, 12, 13));

      expect(result.asLeft(), isA<RecurringOweRecordAlreadyEndedFailure>());
    });
  });

  group('Equatable props:', () {
    test('Two recurrences built from the same data are equal', () {
      expect(buildRecurrence(), equals(buildRecurrence()));
    });

    test('Different cursor or end date make them different', () {
      expect(
        buildRecurrence(),
        isNot(
          equals(buildRecurrence(lastGeneratedPeriod: YearMonth(2026, 10))),
        ),
      );
      expect(
        buildRecurrence(),
        isNot(equals(buildRecurrence(endedAt: DateTime(2026, 12, 1)))),
      );
    });
  });
}
