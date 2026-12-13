import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/error/exceptions/mapping_exceptions.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/data/adapters/owe_record_adapter.dart';
import 'package:owe_me/src/data/models/monetary_record_model.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

void main() {
  OweRecord buildEntity({int? recurrenceId, YearMonth? recurrencePeriod}) {
    return OweRecord.create(
      id: 12,
      amount: RecordAmount.create(const Money(cents: 1500)).asRight(),
      date: DateTime(2026, 12, 10),
      description: 'Streaming',
      oweType: OweType.debt,
      recurrenceId: recurrenceId,
      recurrencePeriod: recurrencePeriod,
    ).asRight();
  }

  group('recurrence link:', () {
    test('A record added directly has no link in the model', () {
      final model = OweRecordAdapter.toModel(
        entity: buildEntity(),
        debtorId: 3,
      );

      expect(model.recurrenceId, isNull);
      expect(model.recurrencePeriod, isNull);
    });

    test('A recurring record writes its recurrence and month', () {
      final model = OweRecordAdapter.toModel(
        entity: buildEntity(
          recurrenceId: 7,
          recurrencePeriod: YearMonth(2026, 12),
        ),
        debtorId: 3,
      );

      expect(model.recurrenceId, 7);
      expect(model.recurrencePeriod, '2026-12');
    });

    test('It round-trips a recurring record', () {
      final entity = buildEntity(
        recurrenceId: 7,
        recurrencePeriod: YearMonth(2026, 12),
      );

      expect(
        OweRecordAdapter.toEntity(
          OweRecordAdapter.toModel(entity: entity, debtorId: 3),
        ),
        entity,
      );
    });

    test('A malformed month throws DataIntegrityException', () {
      const model = OweRecordModel(
        id: 12,
        debtorId: 3,
        amountInCents: 1500,
        description: 'Streaming',
        date: '2026-12-10T00:00:00.000',
        oweType: 'debt',
        recurrenceId: 7,
        recurrencePeriod: 'dezembro',
      );

      expect(
        () => OweRecordAdapter.toEntity(model),
        throwsA(isA<DataIntegrityException>()),
      );
    });
  });
}
