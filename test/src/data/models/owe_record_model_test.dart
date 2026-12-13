import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/data/models/monetary_record_model.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';

void main() {
  const id = 1;
  const debtorId = 2;
  const amountInCents = 12345;
  const description = 'Lunch';
  const date = '2024-01-01T12:00:00.000';
  final oweType = OweType.debt.name;

  final model = OweRecordModel(
    id: id,
    debtorId: debtorId,
    amountInCents: amountInCents,
    description: description,
    date: date,
    oweType: OweType.debt.name,
  );

  group('Equatable props:', () {
    test('When two models have the same props, they should be equal', () {
      final second = OweRecordModel(
        id: id,
        debtorId: debtorId,
        amountInCents: amountInCents,
        description: description,
        date: date,
        oweType: oweType,
      );

      expect(model, equals(second));
    });

    test('When two models have different [id], they should not be equal', () {
      final second = OweRecordModel(
        id: 2,
        debtorId: debtorId,
        amountInCents: amountInCents,
        description: description,
        date: date,
        oweType: oweType,
      );

      expect(model, isNot(equals(second)));
    });

    test(
      'When two models have different [debtorId], they should not be equal',
      () {
        final second = OweRecordModel(
          id: id,
          debtorId: 3,
          amountInCents: amountInCents,
          description: description,
          date: date,
          oweType: oweType,
        );

        expect(model, isNot(equals(second)));
      },
    );

    test('When two models have different [amountInCents], they should not be equal', () {
      final second = OweRecordModel(
        id: id,
        debtorId: debtorId,
        amountInCents: 54321,
        description: description,
        date: date,
        oweType: oweType,
      );

      expect(model, isNot(equals(second)));
    });

    test(
      'When two models have different [description], they should not be equal',
      () {
        final second = OweRecordModel(
          id: id,
          debtorId: debtorId,
          amountInCents: amountInCents,
          description: 'Dinner',
          date: date,
          oweType: oweType,
        );

        expect(model, isNot(equals(second)));
      },
    );

    test('When two models have different [date], they should not be equal', () {
      final second = OweRecordModel(
        id: id,
        debtorId: debtorId,
        amountInCents: amountInCents,
        description: description,
        date: '2024-01-02T12:00:00.000',
        oweType: oweType,
      );

      expect(model, isNot(equals(second)));
    });

    test(
      'When two models have different [oweType], they should not be equal',
      () {
        final second = OweRecordModel(
          id: id,
          debtorId: debtorId,
          amountInCents: amountInCents,
          description: description,
          date: date,
          oweType: OweType.credit.name,
        );

        expect(model, isNot(equals(second)));
      },
    );

    test('When two models have different [recurrenceId] or [recurrencePeriod], they should not be equal', () {
      OweRecordModel withLink({int? recurrenceId, String? recurrencePeriod}) {
        return OweRecordModel(
          id: id,
          debtorId: debtorId,
          amountInCents: amountInCents,
          description: description,
          date: date,
          oweType: oweType,
          recurrenceId: recurrenceId,
          recurrencePeriod: recurrencePeriod,
        );
      }

      final linked = withLink(recurrenceId: 7, recurrencePeriod: '2026-03');

      expect(model, isNot(equals(linked)));
      expect(
        linked,
        isNot(equals(withLink(recurrenceId: 8, recurrencePeriod: '2026-03'))),
      );
      expect(
        linked,
        isNot(equals(withLink(recurrenceId: 7, recurrencePeriod: '2026-04'))),
      );
    });
  });

  group('fromMap tests', () {
    test('should create a valid model from map', () {
      final map = {
        'id': id,
        'debtor_id': debtorId,
        'amount_in_cents': amountInCents,
        'description': description,
        'date': date,
        'owe_type': 'debt',
        'recurrence_id': null,
        'recurrence_period': null,
      };
      final result = OweRecordModel.fromMap(map);
      expect(result, equals(model));
    });

    test('should read the recurrence link', () {
      final map = {
        'id': id,
        'debtor_id': debtorId,
        'amount_in_cents': amountInCents,
        'description': description,
        'date': date,
        'owe_type': 'debt',
        'recurrence_id': 7,
        'recurrence_period': '2026-03',
      };

      final result = OweRecordModel.fromMap(map);

      expect(result.recurrenceId, 7);
      expect(result.recurrencePeriod, '2026-03');
    });
  });

  group('toMap tests', () {
    test('should return a valid map from model', () {
      final expectedMap = {
        'id': id,
        'debtor_id': debtorId,
        'amount_in_cents': amountInCents,
        'description': description,
        'date': date,
        'owe_type': 'debt',
        'recurrence_id': null,
        'recurrence_period': null,
      };
      expect(model.toMap(), equals(expectedMap));
    });

    test('should write the recurrence link', () {
      final linked = OweRecordModel(
        id: id,
        debtorId: debtorId,
        amountInCents: amountInCents,
        description: description,
        date: date,
        oweType: oweType,
        recurrenceId: 7,
        recurrencePeriod: '2026-03',
      );

      expect(linked.toMap()['recurrence_id'], 7);
      expect(linked.toMap()['recurrence_period'], '2026-03');
    });
  });
}
