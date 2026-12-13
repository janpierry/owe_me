import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/failures/owe_record_failures.dart';
import 'package:owe_me/src/domain/validation/failures/description_validation_failures.dart';
import 'package:owe_me/src/domain/validation/rules/description_rules.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

void main() {
  final amount = RecordAmount.create(Money(cents: 100)).asRight();
  final date = DateTime(2023);

  OweRecord buildOweRecord({
    int? id = 1,
    String? description = 'Description',
    OweType oweType = OweType.debt,
  }) {
    return OweRecord.create(
      id: id,
      amount: amount,
      date: date,
      description: description,
      oweType: oweType,
    ).asRight();
  }

  group('create validation:', () {
    test('When description is null, it returns an OweRecord', () {
      final result = OweRecord.create(
        id: 1,
        amount: amount,
        date: date,
        description: null,
        oweType: OweType.debt,
      );

      expect(result.asRight(), isA<OweRecord>());
    });

    test('When description exceeds the limit, it fails with DescriptionExceedsLimitFailure as cause', () {
      final result = OweRecord.create(
        id: 1,
        amount: amount,
        date: date,
        description: 'a' * (DescriptionRules.maxLength + 1),
        oweType: OweType.debt,
      );

      expect(result.asLeft(), isA<OweRecordValidationFailure>());
      expect(result.asLeft().cause, isA<DescriptionExceedsLimitFailure>());
    });

    test('When description is within the limit, it returns an OweRecord', () {
      final result = OweRecord.create(
        id: 1,
        amount: amount,
        date: date,
        description: 'Almoço',
        oweType: OweType.debt,
      );

      expect(result.asRight(), isA<OweRecord>());
    });

    test('When copyWith sets an over-limit description, it returns a Left', () {
      final record = buildOweRecord();

      final result = record.copyWith(
        description: 'a' * (DescriptionRules.maxLength + 1),
      );

      expect(result.asLeft(), isA<OweRecordValidationFailure>());
      expect(result.asLeft().cause, isA<DescriptionExceedsLimitFailure>());
    });
  });

  group('OweRecord Equatable props:', () {
    final entity = buildOweRecord();

    test('When two OweRecords have the same props, they should be equal', () {
      expect(entity, equals(buildOweRecord()));
    });

    test(
      'When two OweRecords are built from identical data, they should be equal',
      () {
        OweRecord buildFromScratch() => OweRecord.create(
          id: 1,
          amount: RecordAmount.create(const Money(cents: 100)).asRight(),
          date: DateTime(2023),
          description: 'Description',
          oweType: OweType.debt,
        ).asRight();

        expect(buildFromScratch(), equals(buildFromScratch()));
      },
    );

    test(
      'When two OweRecords have different [id], they should not be equal',
      () {
        expect(entity, isNot(equals(buildOweRecord(id: 2))));
      },
    );

    test(
      'When two OweRecords have different [amount], they should not be equal',
      () {
        final second = OweRecord.create(
          id: 1,
          amount: RecordAmount.create(Money(cents: 200)).asRight(),
          date: date,
          description: 'Description',
          oweType: OweType.debt,
        ).asRight();

        expect(entity, isNot(equals(second)));
      },
    );

    test(
      'When two OweRecords have different [date], they should not be equal',
      () {
        final second = OweRecord.create(
          id: 1,
          amount: amount,
          date: DateTime(2024),
          description: 'Description',
          oweType: OweType.debt,
        ).asRight();

        expect(entity, isNot(equals(second)));
      },
    );

    test('When two OweRecords have different [description], they should not be equal', () {
      expect(
        entity,
        isNot(equals(buildOweRecord(description: 'Another Description'))),
      );
    });

    test(
      'When two OweRecords have different [type], they should not be equal',
      () {
        expect(entity, isNot(equals(buildOweRecord(oweType: OweType.credit))));
      },
    );

    test('When two OweRecords have a different recurrence link, they should not be equal', () {
      OweRecord linked({int? recurrenceId, YearMonth? recurrencePeriod}) {
        return OweRecord.create(
          id: 1,
          amount: amount,
          date: date,
          description: 'Description',
          oweType: OweType.debt,
          recurrenceId: recurrenceId,
          recurrencePeriod: recurrencePeriod,
        ).asRight();
      }

      final march = linked(
        recurrenceId: 7,
        recurrencePeriod: YearMonth(2026, 3),
      );

      expect(entity, isNot(equals(march)));
      expect(
        march,
        isNot(
          equals(linked(recurrenceId: 8, recurrencePeriod: YearMonth(2026, 3))),
        ),
      );
      expect(
        march,
        isNot(
          equals(linked(recurrenceId: 7, recurrencePeriod: YearMonth(2026, 4))),
        ),
      );
    });
  });

  group('recurrence link:', () {
    test('A record added directly has no recurrence link', () {
      final record = buildOweRecord();

      expect(record.recurrenceId, isNull);
      expect(record.recurrencePeriod, isNull);
    });

    test('copyWith keeps the recurrence link', () {
      final record = OweRecord.create(
        id: 1,
        amount: amount,
        date: date,
        description: 'Streaming',
        oweType: OweType.debt,
        recurrenceId: 7,
        recurrencePeriod: YearMonth(2026, 3),
      ).asRight();

      final edited = record
          .copyWith(amount: RecordAmount.create(Money(cents: 999)).asRight())
          .asRight();

      expect(edited.recurrenceId, 7);
      expect(edited.recurrencePeriod, YearMonth(2026, 3));
    });
  });

  group('withId:', () {
    test('A new record gets the id it was saved with, and nothing else '
        'changes', () {
      final record = OweRecord.create(
        id: null,
        amount: amount,
        date: date,
        description: 'Streaming',
        oweType: OweType.credit,
        recurrenceId: 7,
        recurrencePeriod: YearMonth(2026, 3),
      ).asRight();

      final saved = record.withId(12);

      expect(saved.id, 12);
      expect(
        saved,
        OweRecord.create(
          id: 12,
          amount: amount,
          date: date,
          description: 'Streaming',
          oweType: OweType.credit,
          recurrenceId: 7,
          recurrencePeriod: YearMonth(2026, 3),
        ).asRight(),
      );
    });
  });
}
