import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/data/models/recurring_owe_record_model.dart';

void main() {
  const model = RecurringOweRecordModel(
    id: 7,
    debtorId: 3,
    oweType: 'debt',
    amountInCents: 1500,
    description: 'Streaming',
    startDate: '2026-10-10T00:00:00.000',
    dayOfMonth: 10,
    occurrences: 12,
    lastGeneratedPeriod: '2026-12',
    endedAt: null,
  );

  const map = {
    'id': 7,
    'debtor_id': 3,
    'owe_type': 'debt',
    'amount_in_cents': 1500,
    'description': 'Streaming',
    'start_date': '2026-10-10T00:00:00.000',
    'day_of_month': 10,
    'occurrences': 12,
    'last_generated_period': '2026-12',
    'ended_at': null,
  };

  test('tableName is recurring_owe_records', () {
    expect(model.tableName, 'recurring_owe_records');
  });

  test('fromMap builds the model', () {
    expect(RecurringOweRecordModel.fromMap(map), model);
  });

  test('toMap writes every column', () {
    expect(model.toMap(), map);
  });

  group('Equatable props:', () {
    RecurringOweRecordModel copy({
      String? lastGeneratedPeriod = '2026-12',
      String? endedAt,
      int? occurrences = 12,
    }) {
      return RecurringOweRecordModel(
        id: 7,
        debtorId: 3,
        oweType: 'debt',
        amountInCents: 1500,
        description: 'Streaming',
        startDate: '2026-10-10T00:00:00.000',
        dayOfMonth: 10,
        occurrences: occurrences,
        lastGeneratedPeriod: lastGeneratedPeriod,
        endedAt: endedAt,
      );
    }

    test('Two models with the same values are equal', () {
      expect(model, copy());
    });

    test('A different cursor, end date or limit makes them different', () {
      expect(model, isNot(copy(lastGeneratedPeriod: '2027-01')));
      expect(model, isNot(copy(endedAt: '2026-12-13T00:00:00.000')));
      expect(model, isNot(copy(occurrences: null)));
    });
  });
}
