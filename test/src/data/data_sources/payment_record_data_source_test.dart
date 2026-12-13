import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/data/data_sources/owe_me_data_base.dart';
import 'package:owe_me/src/data/data_sources/payment_record_data_source.dart';
import 'package:owe_me/src/data/models/monetary_record_model.dart';
import 'package:sqflite/sqflite.dart';

class MockOweMeDatabase extends Mock implements OweMeDatabase {}

class MockDatabase extends Mock implements Database {}

void main() {
  late MockDatabase database;
  late PaymentRecordDataSourceImpl dataSource;

  setUp(() {
    final oweMeDatabase = MockOweMeDatabase();
    database = MockDatabase();
    when(() => oweMeDatabase.database).thenAnswer((_) async => database);
    dataSource = PaymentRecordDataSourceImpl(oweMeDatabase: oweMeDatabase);
  });

  void stubQuery(List<Map<String, Object?>> rows) {
    when(
      () => database.query(
        any(),
        orderBy: any(named: 'orderBy'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async => rows);
  }

  group('queryLatestPaymentRecord', () {
    test('reads the one payment with the latest date, whoever it is from, '
        'the last one saved winning a tie', () async {
      stubQuery([
        {
          'id': 9,
          'debtor_id': 2,
          'amount_in_cents': 9500,
          'date': '2026-12-10T09:30:00.000',
          'payment_type': 'pix',
        },
      ]);

      final latest = await dataSource.queryLatestPaymentRecord();

      expect(
        latest,
        const PaymentRecordModel(
          id: 9,
          debtorId: 2,
          amountInCents: 9500,
          date: '2026-12-10T09:30:00.000',
          paymentType: 'pix',
        ),
      );
      verify(
        () => database.query(
          PaymentRecordModel.table,
          orderBy: 'date DESC, id DESC',
          limit: 1,
        ),
      ).called(1);
    });

    test('is null before the first payment', () async {
      stubQuery([]);

      expect(await dataSource.queryLatestPaymentRecord(), isNull);
    });
  });
}
