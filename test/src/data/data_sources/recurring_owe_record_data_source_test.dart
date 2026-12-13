import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/data/data_sources/owe_me_data_base.dart';
import 'package:owe_me/src/data/data_sources/recurring_owe_record_data_source.dart';
import 'package:owe_me/src/data/models/debtor_model.dart';
import 'package:owe_me/src/data/models/monetary_record_model.dart';
import 'package:owe_me/src/data/models/recurrence_generation_model.dart';
import 'package:owe_me/src/data/models/recurring_owe_record_model.dart';
import 'package:sqflite/sqflite.dart';

class MockOweMeDatabase extends Mock implements OweMeDatabase {}

class MockDatabase extends Mock implements Database {}

class MockTransaction extends Mock implements Transaction {}

void main() {
  late RecurringOweRecordDataSourceImpl dataSource;
  late MockOweMeDatabase mockOweMeDatabase;
  late MockDatabase mockDatabase;
  late MockTransaction mockTransaction;

  const addToBalanceSql =
      'UPDATE ${DebtorModel.table} '
      'SET total_debt_in_cents = total_debt_in_cents + ? '
      'WHERE id = ?';

  RecurringOweRecordModel buildRecurrenceModel({
    int? id = 7,
    String? lastGeneratedPeriod = '2026-12',
    String? endedAt,
  }) {
    return RecurringOweRecordModel(
      id: id,
      debtorId: 3,
      oweType: 'debt',
      amountInCents: 1500,
      description: 'Streaming',
      startDate: '2026-10-10T00:00:00.000',
      dayOfMonth: 10,
      occurrences: null,
      lastGeneratedPeriod: lastGeneratedPeriod,
      endedAt: endedAt,
    );
  }

  GeneratedOweRecordModel buildGeneratedRecord(
    String period, {
    int? recurrenceId = 7,
    int delta = 1500,
  }) {
    return GeneratedOweRecordModel(
      record: OweRecordModel(
        id: null,
        debtorId: 3,
        amountInCents: 1500,
        description: 'Streaming',
        date: '$period-10T00:00:00.000',
        oweType: 'debt',
        recurrenceId: recurrenceId,
        recurrencePeriod: period,
      ),
      balanceDeltaInCents: delta,
    );
  }

  setUpAll(() {
    registerFallbackValue(<String, Object?>{});
    registerFallbackValue(<Object?>[]);
    registerFallbackValue(ConflictAlgorithm.ignore);
    registerFallbackValue((Transaction _) async => 0);
  });

  setUp(() {
    mockOweMeDatabase = MockOweMeDatabase();
    mockDatabase = MockDatabase();
    mockTransaction = MockTransaction();
    dataSource = RecurringOweRecordDataSourceImpl(
      oweMeDatabase: mockOweMeDatabase,
    );

    when(() => mockOweMeDatabase.database)
        .thenAnswer((_) async => mockDatabase);
    when(() => mockDatabase.transaction<int>(any())).thenAnswer((invocation) {
      final action =
          invocation.positionalArguments.first
              as Future<int> Function(Transaction);
      return action(mockTransaction);
    });
    when(() => mockTransaction.rawUpdate(any(), any()))
        .thenAnswer((_) async => 1);
  });

  /// Inserts into owe_records answer with [rowIds] in order (0 = ignored by
  /// the unique index); the recurrence insert answers with 7.
  void stubInserts({List<int> rowIds = const [100, 101, 102]}) {
    final pending = [...rowIds];
    when(
      () => mockTransaction.insert(
        any(),
        any(),
        conflictAlgorithm: any(named: 'conflictAlgorithm'),
      ),
    ).thenAnswer((invocation) async {
      final table = invocation.positionalArguments.first as String;
      return table == RecurringOweRecordModel.table ? 7 : pending.removeAt(0);
    });
  }

  List<Map<String, Object?>> insertedRecordMaps() {
    return verify(
      () => mockTransaction.insert(
        OweRecordModel.table,
        captureAny(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      ),
    ).captured.cast<Map<String, Object?>>();
  }

  group('insertGeneratedRecords', () {
    test(
      'It inserts every record ignoring duplicates, all in one transaction',
      () async {
        stubInserts();

        await dataSource.insertGeneratedRecords([
          RecurrenceGenerationModel(
            recurrence: buildRecurrenceModel(),
            records: [
              buildGeneratedRecord('2026-10'),
              buildGeneratedRecord('2026-11'),
              buildGeneratedRecord('2026-12'),
            ],
          ),
        ]);

        verify(() => mockDatabase.transaction<int>(any())).called(1);
        final maps = insertedRecordMaps();
        expect(maps.map((map) => map['recurrence_period']), [
          '2026-10',
          '2026-11',
          '2026-12',
        ]);
        expect(maps.map((map) => map['recurrence_id']), everyElement(7));
        expect(maps.any((map) => map.containsKey('id')), isFalse);
      },
    );

    test(
      'It adds each inserted record to the balance with a relative update',
      () async {
        stubInserts(rowIds: [100, 101]);

        final insertedCount = await dataSource.insertGeneratedRecords([
          RecurrenceGenerationModel(
            recurrence: buildRecurrenceModel(lastGeneratedPeriod: '2026-11'),
            records: [
              buildGeneratedRecord('2026-10'),
              buildGeneratedRecord('2026-11'),
            ],
          ),
        ]);

        expect(insertedCount, 2);
        verify(() => mockTransaction.rawUpdate(addToBalanceSql, [1500, 3]))
            .called(2);
      },
    );

    test('Idempotent: a record the unique index ignored is not counted or added to the balance', () async {
      // Another run already created October and November.
      stubInserts(rowIds: [0, 0, 102]);

      final insertedCount = await dataSource.insertGeneratedRecords([
        RecurrenceGenerationModel(
          recurrence: buildRecurrenceModel(),
          records: [
            buildGeneratedRecord('2026-10'),
            buildGeneratedRecord('2026-11'),
            buildGeneratedRecord('2026-12'),
          ],
        ),
      ]);

      expect(insertedCount, 1);
      verify(() => mockTransaction.rawUpdate(addToBalanceSql, [1500, 3]))
          .called(1);
    });

    test(
      'Idempotent: when every record already exists, the balance is untouched',
      () async {
        stubInserts(rowIds: [0, 0]);

        final insertedCount = await dataSource.insertGeneratedRecords([
          RecurrenceGenerationModel(
            recurrence: buildRecurrenceModel(lastGeneratedPeriod: '2026-11'),
            records: [
              buildGeneratedRecord('2026-10'),
              buildGeneratedRecord('2026-11'),
            ],
          ),
        ]);

        expect(insertedCount, 0);
        verifyNever(() => mockTransaction.rawUpdate(addToBalanceSql, any()));
      },
    );

    test('A credit lowers the balance by its delta', () async {
      stubInserts(rowIds: [100]);

      await dataSource.insertGeneratedRecords([
        RecurrenceGenerationModel(
          recurrence: buildRecurrenceModel(lastGeneratedPeriod: '2026-10'),
          records: [buildGeneratedRecord('2026-10', delta: -1500)],
        ),
      ]);

      verify(() => mockTransaction.rawUpdate(addToBalanceSql, [-1500, 3]))
          .called(1);
    });

    test('It moves the cursor forward only, never back', () async {
      stubInserts(rowIds: [100]);

      await dataSource.insertGeneratedRecords([
        RecurrenceGenerationModel(
          recurrence: buildRecurrenceModel(lastGeneratedPeriod: '2026-12'),
          records: [buildGeneratedRecord('2026-12')],
        ),
      ]);

      final cursorUpdate = verify(
        () => mockTransaction.rawUpdate(
          captureAny(that: contains('last_generated_period')),
          captureAny(),
        ),
      ).captured;
      expect(
        cursorUpdate[0],
        contains(
          'AND (last_generated_period IS NULL OR last_generated_period < ?)',
        ),
      );
      expect(cursorUpdate[1], ['2026-12', 7, '2026-12']);
    });

    test('It saves several recurrences in the same transaction', () async {
      stubInserts(rowIds: [100, 101]);

      final insertedCount = await dataSource.insertGeneratedRecords([
        RecurrenceGenerationModel(
          recurrence: buildRecurrenceModel(id: 7),
          records: [buildGeneratedRecord('2026-12', recurrenceId: 7)],
        ),
        RecurrenceGenerationModel(
          recurrence: buildRecurrenceModel(id: 8),
          records: [buildGeneratedRecord('2026-12', recurrenceId: 8)],
        ),
      ]);

      expect(insertedCount, 2);
      verify(() => mockDatabase.transaction<int>(any())).called(1);
      expect(insertedRecordMaps().map((map) => map['recurrence_id']), [7, 8]);
    });

    test('When an insert throws, it rethrows', () async {
      when(
        () => mockTransaction.insert(
          any(),
          any(),
          conflictAlgorithm: any(named: 'conflictAlgorithm'),
        ),
      ).thenThrow(Exception('FOREIGN KEY constraint failed'));

      expect(
        () => dataSource.insertGeneratedRecords([
          RecurrenceGenerationModel(
            recurrence: buildRecurrenceModel(),
            records: [buildGeneratedRecord('2026-12')],
          ),
        ]),
        throwsException,
      );
    });
  });

  group('insertRecurrenceWithRecords', () {
    test(
      'It inserts the recurrence, then its records linked to the new id',
      () async {
        stubInserts(rowIds: [100, 101]);

        final recurrenceId = await dataSource.insertRecurrenceWithRecords(
          RecurrenceGenerationModel(
            recurrence: buildRecurrenceModel(
              id: null,
              lastGeneratedPeriod: '2026-11',
            ),
            records: [
              buildGeneratedRecord('2026-10', recurrenceId: null),
              buildGeneratedRecord('2026-11', recurrenceId: null),
            ],
          ),
        );

        expect(recurrenceId, 7);
        verify(() => mockDatabase.transaction<int>(any())).called(1);
        final recurrenceMap =
            verify(
                  () => mockTransaction.insert(
                    RecurringOweRecordModel.table,
                    captureAny(),
                  ),
                ).captured.single
                as Map<String, Object?>;
        expect(recurrenceMap.containsKey('id'), isFalse);
        expect(recurrenceMap['last_generated_period'], '2026-11');
        expect(
          insertedRecordMaps().map((map) => map['recurrence_id']),
          everyElement(7),
        );
        verify(() => mockTransaction.rawUpdate(addToBalanceSql, [1500, 3]))
            .called(2);
      },
    );
  });

  group('updateRecurrenceTerms', () {
    test('It updates only the editable columns', () async {
      when(
        () => mockDatabase.update(
          any(),
          any(),
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
        ),
      ).thenAnswer((_) async => 1);

      await dataSource.updateRecurrenceTerms(buildRecurrenceModel());

      final captured = verify(
        () => mockDatabase.update(
          RecurringOweRecordModel.table,
          captureAny(),
          where: 'id = ?',
          whereArgs: [7],
        ),
      ).captured;
      expect(captured.single, {
        'amount_in_cents': 1500,
        'description': 'Streaming',
        'day_of_month': 10,
        'occurrences': null,
      });
    });
  });

  group('updateRecurrenceEnd', () {
    test('It saves the end date unless it was already ended', () async {
      when(
        () => mockDatabase.update(
          any(),
          any(),
          where: any(named: 'where'),
          whereArgs: any(named: 'whereArgs'),
        ),
      ).thenAnswer((_) async => 1);

      await dataSource.updateRecurrenceEnd(
        buildRecurrenceModel(endedAt: '2026-12-13T00:00:00.000'),
      );

      verify(
        () => mockDatabase.update(
          RecurringOweRecordModel.table,
          {'ended_at': '2026-12-13T00:00:00.000'},
          where: 'id = ? AND ended_at IS NULL',
          whereArgs: [7],
        ),
      ).called(1);
    });
  });

  group('queries', () {
    final row = buildRecurrenceModel().toMap();

    test(
      'queryRecurrencesByDebtorId returns the person\'s recurrences in order',
      () async {
        when(
          () => mockDatabase.query(
            RecurringOweRecordModel.table,
            where: 'debtor_id = ?',
            whereArgs: [3],
            orderBy: 'id',
          ),
        ).thenAnswer((_) async => [row]);

        final result = await dataSource.queryRecurrencesByDebtorId(3);

        expect(result, [buildRecurrenceModel()]);
      },
    );

    test('queryUnendedRecurrences returns the ones not ended yet', () async {
      when(
        () => mockDatabase.query(
          RecurringOweRecordModel.table,
          where: 'ended_at IS NULL',
          orderBy: 'id',
        ),
      ).thenAnswer((_) async => [row]);

      final result = await dataSource.queryUnendedRecurrences();

      expect(result, [buildRecurrenceModel()]);
    });
  });
}
