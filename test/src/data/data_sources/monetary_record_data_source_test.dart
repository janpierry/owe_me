import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/data/data_sources/monetary_record_data_source.dart';
import 'package:owe_me/src/data/data_sources/owe_me_data_base.dart';
import 'package:owe_me/src/data/data_sources/owe_record_data_source.dart';
import 'package:owe_me/src/data/data_sources/payment_record_data_source.dart';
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
  });

  group('updateMonetaryRecordAndUpdateDebtor', () {
    test(
      'Editing a recurring record leaves its recurrence link as stored',
      () async {
        await dataSource.updateMonetaryRecordAndUpdateDebtor(
          recurringRecord,
          9500,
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
    test('Inserting a recurring record keeps its recurrence link', () async {
      await dataSource.insertMonetaryRecordAndUpdateDebtor(
        recurringRecord,
        9500,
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
