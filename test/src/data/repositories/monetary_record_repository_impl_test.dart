import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/error/failures/mapping_failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/data/data_sources/monetary_record_data_source.dart';
import 'package:owe_me/src/data/models/monetary_record_model.dart';
import 'package:owe_me/src/data/repositories/monetary_record_repository_impl.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';

class MockMonetaryRecordDataSource extends Mock
    implements MonetaryRecordDataSource {}

void main() {
  late MockMonetaryRecordDataSource dataSource;
  late MonetaryRecordRepositoryImpl repository;

  PaymentRecordModel paymentModel({String type = 'cash', int cents = 9500}) {
    return PaymentRecordModel(
      id: 9,
      debtorId: 2,
      amountInCents: cents,
      date: '2026-12-10T09:30:00.000',
      paymentType: type,
    );
  }

  // The total in memory is stale on purpose: a recurring record was created
  // in the background after Ana was loaded. It must never be written.
  final ana = Debtor.create(
    id: 3,
    nickname: 'Ana Paula',
    totalDebt: const Money(cents: 999999),
  ).asRight();

  RecordAmount amount(int cents) =>
      RecordAmount.create(Money(cents: cents)).asRight();

  OweRecord oweRecord(int cents, OweType oweType) => OweRecord.create(
    id: 12,
    amount: amount(cents),
    description: 'Streaming',
    date: DateTime(2026, 12, 10),
    oweType: oweType,
  ).asRight();

  final payment = PaymentRecord(
    id: 13,
    amount: amount(3000),
    date: DateTime(2026, 12, 11),
    paymentMethod: PaymentMethod.pix,
  );

  setUpAll(
    () => registerFallbackValue(
      const OweRecordModel(
        id: null,
        debtorId: 0,
        amountInCents: 0,
        description: null,
        date: '',
        oweType: 'debt',
      ),
    ),
  );

  setUp(() {
    dataSource = MockMonetaryRecordDataSource();
    repository = MonetaryRecordRepositoryImpl(
      monetaryRecordDataSource: dataSource,
    );
    when(() => dataSource.insertMonetaryRecordAndUpdateDebtor(any(), any()))
        .thenAnswer((_) async {});
    when(() => dataSource.updateMonetaryRecordAndUpdateDebtor(any(), any()))
        .thenAnswer((_) async {});
    when(() => dataSource.deleteMonetaryRecordAndUpdateDebtor(any(), any()))
        .thenAnswer((_) async {});
  });

  group('loadLastPaymentMethod', () {
    test('is the method of the latest payment', () async {
      when(() => dataSource.queryLatestPaymentRecord())
          .thenAnswer((_) async => paymentModel(type: 'cash'));

      final result = await repository.loadLastPaymentMethod();

      expect(result.asRight(), PaymentMethod.cash);
    });

    test('is null before the first payment', () async {
      when(() => dataSource.queryLatestPaymentRecord())
          .thenAnswer((_) async => null);

      final result = await repository.loadLastPaymentMethod();

      expect(result.isRight(), isTrue);
      expect(result.asRight(), isNull);
    });

    test('reports a stored payment that is not valid', () async {
      when(() => dataSource.queryLatestPaymentRecord())
          .thenAnswer((_) async => paymentModel(cents: 0));

      final result = await repository.loadLastPaymentMethod();

      expect(result.asLeft(), isA<DataIntegrityFailure>());
    });

    test('reports a failed query', () async {
      when(() => dataSource.queryLatestPaymentRecord())
          .thenThrow(Exception('database is locked'));

      final result = await repository.loadLastPaymentMethod();

      expect(result.asLeft(), isA<DefaultFailure>());
    });
  });

  int insertedDelta() =>
      verify(
            () => dataSource.insertMonetaryRecordAndUpdateDebtor(
              any(),
              captureAny(),
            ),
          ).captured.single
          as int;

  group('the balance moves by what the record changes, not by the total in '
      'memory', () {
    test('a "Me deve" adds its amount', () async {
      final result = await repository.addMonetaryRecordAndUpdateDebtor(
        oweRecord(1500, OweType.debt),
        ana,
      );

      expect(result, const Right(null));
      expect(insertedDelta(), 1500);
    });

    test('an "Eu devo" takes its amount away', () async {
      await repository.addMonetaryRecordAndUpdateDebtor(
        oweRecord(1500, OweType.credit),
        ana,
      );

      expect(insertedDelta(), -1500);
    });

    test('a payment takes its amount away', () async {
      await repository.addMonetaryRecordAndUpdateDebtor(payment, ana);

      expect(insertedDelta(), -3000);
    });

    test('an edit adds the new amount and takes the old one away', () async {
      await repository.editMonetaryRecordAndUpdateDebtor(
        oweRecord(1800, OweType.debt),
        oweRecord(1500, OweType.debt),
        ana,
      );

      final delta =
          verify(
                () => dataSource.updateMonetaryRecordAndUpdateDebtor(
                  any(),
                  captureAny(),
                ),
              ).captured.single
              as int;
      expect(delta, 300);
    });

    test('an edit from "Me deve" to "Eu devo" undoes one and applies the '
        'other', () async {
      await repository.editMonetaryRecordAndUpdateDebtor(
        oweRecord(1500, OweType.credit),
        oweRecord(1500, OweType.debt),
        ana,
      );

      final delta =
          verify(
                () => dataSource.updateMonetaryRecordAndUpdateDebtor(
                  any(),
                  captureAny(),
                ),
              ).captured.single
              as int;
      expect(delta, -3000);
    });

    test('removing takes back what the record added', () async {
      await repository.removeMonetaryRecordAndUpdateDebtor(
        oweRecord(1500, OweType.debt),
        ana,
      );

      final delta =
          verify(
                () => dataSource.deleteMonetaryRecordAndUpdateDebtor(
                  any(),
                  captureAny(),
                ),
              ).captured.single
              as int;
      expect(delta, -1500);
    });

    test('removing a payment gives its amount back', () async {
      await repository.removeMonetaryRecordAndUpdateDebtor(payment, ana);

      final delta =
          verify(
                () => dataSource.deleteMonetaryRecordAndUpdateDebtor(
                  any(),
                  captureAny(),
                ),
              ).captured.single
              as int;
      expect(delta, 3000);
    });
  });
}
