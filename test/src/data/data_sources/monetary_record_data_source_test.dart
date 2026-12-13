import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/data/data_sources/monetary_record_data_source.dart';
import 'package:owe_me/src/data/data_sources/owe_me_data_base.dart';
import 'package:owe_me/src/data/data_sources/owe_record_data_source.dart';
import 'package:owe_me/src/data/data_sources/payment_record_data_source.dart';
import 'package:owe_me/src/data/models/debtor_model.dart';
import 'package:owe_me/src/data/models/monetary_record_model.dart';
import 'package:sqflite/sqflite.dart';

class MockOweMeDatabase extends Mock implements OweMeDatabase {}

class MockDatabase extends Mock implements Database {}

class MockTransaction extends Mock implements Transaction {}

class MockOweRecordDataSource extends Mock implements OweRecordDataSource {}

class MockPaymentRecordDataSource extends Mock
    implements PaymentRecordDataSource {}

void main() {
  late MonetaryRecordDataSourceImpl dataSource;
  late MockOweMeDatabase mockOweMeDatabase;
  late MockDatabase mockDatabase;
  late MockTransaction mockTransaction;

  const addToBalanceSql =
      'UPDATE ${DebtorModel.table} '
      'SET total_debt_in_cents = total_debt_in_cents + ? '
      'WHERE id = ?';

  const recurringRecord = OweRecordModel(
    id: 12,
    debtorId: 3,
    amountInCents: 1800,
    description: 'Streaming',
    date: '2026-12-10T00:00:00.000',
    oweType: 'debt',
    recurrenceId: 7,
    recurrencePeriod: '2026-12',
  );

  setUpAll(() {
    registerFallbackValue(<String, Object?>{});
    registerFallbackValue(<Object?>[]);
    registerFallbackValue((Transaction _) async {});
  });

  setUp(() {
    mockOweMeDatabase = MockOweMeDatabase();
    mockDatabase = MockDatabase();
    mockTransaction = MockTransaction();
    dataSource = MonetaryRecordDataSourceImpl(
      oweMeDatabase: mockOweMeDatabase,
      oweRecordDataSource: MockOweRecordDataSource(),
      paymentRecordDataSource: MockPaymentRecordDataSource(),
    );

    when(() => mockOweMeDatabase.database)
        .thenAnswer((_) async => mockDatabase);
    // The data source's transaction callbacks return nothing, which Dart
    // infers as Future<Null>; mocktail matches the type argument exactly.
    when(() => mockDatabase.transaction<Null>(any())).thenAnswer((invocation) {
      final action =
          invocation.positionalArguments.first
              as Future<Null> Function(Transaction);
      return action(mockTransaction);
    });
    // Inserting hands back the new id from inside its transaction.
    when(() => mockDatabase.transaction<int>(any())).thenAnswer((invocation) {
      final action =
          invocation.positionalArguments.first
              as Future<int> Function(Transaction);
      return action(mockTransaction);
    });
    when(
      () => mockTransaction.update(
        any(),
        any(),
        where: any(named: 'where'),
        whereArgs: any(named: 'whereArgs'),
      ),
    ).thenAnswer((_) async => 1);
    when(
      () => mockTransaction.insert(
        any(),
        any(),
        conflictAlgorithm: any(named: 'conflictAlgorithm'),
      ),
    ).thenAnswer((_) async => 12);
    when(
      () => mockTransaction.delete(
        any(),
        where: any(named: 'where'),
        whereArgs: any(named: 'whereArgs'),
      ),
    ).thenAnswer((_) async => 1);
    when(() => mockTransaction.rawUpdate(any(), any()))
        .thenAnswer((_) async => 1);
  });

  /// The person's balance was never overwritten with a total.
  void verifyBalanceNotOverwritten() {
    verifyNever(
      () => mockTransaction.update(
        DebtorModel.table,
        any(),
        where: any(named: 'where'),
        whereArgs: any(named: 'whereArgs'),
      ),
    );
  }

  group('the balance moves by adding to the stored one, so a person loaded '
      'before recurring records were created never writes them away', () {
    test('inserting adds the delta to the person\'s balance', () async {
      await dataSource.insertMonetaryRecordAndUpdateDebtor(
        recurringRecord,
        1800,
      );

      verify(() => mockTransaction.rawUpdate(addToBalanceSql, [1800, 3]))
          .called(1);
      verifyBalanceNotOverwritten();
    });

    test('editing adds the delta to the person\'s balance', () async {
      await dataSource.updateMonetaryRecordAndUpdateDebtor(
        recurringRecord,
        300,
      );

      verify(() => mockTransaction.rawUpdate(addToBalanceSql, [300, 3]))
          .called(1);
      verifyBalanceNotOverwritten();
    });

    test(
      'deleting adds the (negative) delta to the person\'s balance',
      () async {
        await dataSource.deleteMonetaryRecordAndUpdateDebtor(
          recurringRecord,
          -1800,
        );

        verify(
          () => mockTransaction.delete(
            OweRecordModel.table,
            where: 'id = ?',
            whereArgs: [12],
          ),
        ).called(1);
        verify(() => mockTransaction.rawUpdate(addToBalanceSql, [-1800, 3]))
            .called(1);
        verifyBalanceNotOverwritten();
      },
    );
  });

  group('updateMonetaryRecordAndUpdateDebtor', () {
    test(
      'Editing a recurring record leaves its recurrence link as stored',
      () async {
        await dataSource.updateMonetaryRecordAndUpdateDebtor(
          recurringRecord,
          300,
        );

        final recordMap =
            verify(
                  () => mockTransaction.update(
                    OweRecordModel.table,
                    captureAny(),
                    where: 'id = ?',
                    whereArgs: [12],
                  ),
                ).captured.single
                as Map<String, Object?>;
        expect(recordMap.containsKey('recurrence_id'), isFalse);
        expect(recordMap.containsKey('recurrence_period'), isFalse);
        expect(recordMap['amount_in_cents'], 1800);
      },
    );
  });

  group('insertMonetaryRecordAndUpdateDebtor', () {
    const newPayment = PaymentRecordModel(
      id: null,
      debtorId: 3,
      amountInCents: 9500,
      date: '2026-12-05T00:00:00.000',
      paymentType: 'pix',
    );

    Map<String, Object?> insertedMap(String table) =>
        verify(
              () => mockTransaction.insert(
                table,
                captureAny(),
                conflictAlgorithm: any(named: 'conflictAlgorithm'),
              ),
            ).captured.single
            as Map<String, Object?>;

    test(
      'A new record gets its id from SQLite, and that id comes back',
      () async {
        when(
          () => mockTransaction.insert(
            any(),
            any(),
            conflictAlgorithm: any(named: 'conflictAlgorithm'),
          ),
        ).thenAnswer((_) async => 31);

        final id = await dataSource.insertMonetaryRecordAndUpdateDebtor(
          newPayment,
          -9500,
        );

        expect(id, 31);
        expect(
          insertedMap(PaymentRecordModel.table).containsKey('id'),
          isFalse,
        );
        verify(() => mockTransaction.rawUpdate(addToBalanceSql, [-9500, 3]))
            .called(1);
      },
    );

    test('A record that already has an id, as a deleted one put back, is '
        'inserted under that id', () async {
      final id = await dataSource.insertMonetaryRecordAndUpdateDebtor(
        recurringRecord,
        9500,
      );

      expect(id, 12);
      final recordMap = insertedMap(OweRecordModel.table);
      expect(recordMap['id'], 12);
      expect(recordMap['date'], '2026-12-10T00:00:00.000');
      expect(recordMap['description'], 'Streaming');
    });

    test('Inserting a recurring record keeps its recurrence link', () async {
      await dataSource.insertMonetaryRecordAndUpdateDebtor(
        recurringRecord,
        1800,
      );

      final recordMap =
          verify(
                () => mockTransaction.insert(
                  OweRecordModel.table,
                  captureAny(),
                  conflictAlgorithm: any(named: 'conflictAlgorithm'),
                ),
              ).captured.single
              as Map<String, Object?>;
      expect(recordMap['recurrence_id'], 7);
      expect(recordMap['recurrence_period'], '2026-12');
    });
  });
}
