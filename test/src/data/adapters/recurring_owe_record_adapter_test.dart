import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/error/exceptions/mapping_exceptions.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/data/adapters/recurring_owe_record_adapter.dart';
import 'package:owe_me/src/data/models/recurring_owe_record_model.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/validation/rules/description_rules.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

void main() {
  RecurringOweRecord buildEntity({
    int? occurrences = 10,
    YearMonth? lastGeneratedPeriod,
    DateTime? endedAt,
  }) {
    return RecurringOweRecord.create(
      id: 7,
      debtorId: 3,
      oweType: OweType.credit,
      amount: RecordAmount.create(const Money(cents: 28990)).asRight(),
      description: 'Geladeira',
      rule: RecurrenceRule.create(
        startDate: DateTime(2026, 12, 12),
        dayOfMonth: 12,
        occurrences: occurrences,
      ).asRight(),
      lastGeneratedPeriod: lastGeneratedPeriod,
      endedAt: endedAt,
    ).asRight();
  }

  RecurringOweRecordModel buildModel({
    int amountInCents = 28990,
    String? description = 'Geladeira',
    int dayOfMonth = 12,
    String? lastGeneratedPeriod = '2027-01',
  }) {
    return RecurringOweRecordModel(
      id: 7,
      debtorId: 3,
      oweType: 'credit',
      amountInCents: amountInCents,
      description: description,
      startDate: '2026-12-12T00:00:00.000',
      dayOfMonth: dayOfMonth,
      occurrences: 10,
      lastGeneratedPeriod: lastGeneratedPeriod,
      endedAt: null,
    );
  }

  group('toModel:', () {
    test('It writes every field in its storage format', () {
      final model = RecurringOweRecordAdapter.toModel(
        buildEntity(
          lastGeneratedPeriod: YearMonth(2027, 1),
          endedAt: DateTime(2027, 2, 3),
        ),
      );

      expect(model.id, 7);
      expect(model.debtorId, 3);
      expect(model.oweType, 'credit');
      expect(model.amountInCents, 28990);
      expect(model.description, 'Geladeira');
      expect(model.startDate, '2026-12-12T00:00:00.000');
      expect(model.dayOfMonth, 12);
      expect(model.occurrences, 10);
      expect(model.lastGeneratedPeriod, '2027-01');
      expect(model.endedAt, '2027-02-03T00:00:00.000');
    });

    test('A new recurrence has no cursor and no end', () {
      final model = RecurringOweRecordAdapter.toModel(
        buildEntity(occurrences: null),
      );

      expect(model.occurrences, isNull);
      expect(model.lastGeneratedPeriod, isNull);
      expect(model.endedAt, isNull);
    });
  });

  group('toEntity:', () {
    test('It round-trips an entity', () {
      final entity = buildEntity(
        lastGeneratedPeriod: YearMonth(2027, 1),
        endedAt: DateTime(2027, 2, 3),
      );

      expect(
        RecurringOweRecordAdapter.toEntity(
          RecurringOweRecordAdapter.toModel(entity),
        ),
        entity,
      );
    });

    test('It reads the cursor month', () {
      final entity = RecurringOweRecordAdapter.toEntity(buildModel());

      expect(entity.lastGeneratedPeriod, YearMonth(2027, 1));
    });

    test('An invalid amount throws DataIntegrityException', () {
      expect(
        () => RecurringOweRecordAdapter.toEntity(buildModel(amountInCents: 0)),
        throwsA(isA<DataIntegrityException>()),
      );
    });

    test('An invalid day throws DataIntegrityException', () {
      expect(
        () => RecurringOweRecordAdapter.toEntity(buildModel(dayOfMonth: 32)),
        throwsA(isA<DataIntegrityException>()),
      );
    });

    test('An over-limit description throws DataIntegrityException', () {
      expect(
        () => RecurringOweRecordAdapter.toEntity(
          buildModel(description: 'a' * (DescriptionRules.maxLength + 1)),
        ),
        throwsA(isA<DataIntegrityException>()),
      );
    });

    test('A malformed cursor throws DataIntegrityException', () {
      expect(
        () => RecurringOweRecordAdapter.toEntity(
          buildModel(lastGeneratedPeriod: '2027-1'),
        ),
        throwsA(isA<DataIntegrityException>()),
      );
    });
  });
}
