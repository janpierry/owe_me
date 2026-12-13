import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/repositories/monetary_record_repository.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/add_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';

class MockMonetaryRecordRepository extends Mock
    implements MonetaryRecordRepository {}

void main() {
  late MockMonetaryRecordRepository repository;
  late AddMonetaryRecordAndUpdateDebtor addRecord;

  final ana = Debtor.create(
    id: 1,
    nickname: 'Ana',
    totalDebt: const Money(cents: 9500),
  ).asRight();

  final lunch = OweRecord.create(
    id: null,
    amount: RecordAmount.create(const Money(cents: 3200)).asRight(),
    description: 'Almoço',
    date: DateTime(2026, 12, 9),
    oweType: OweType.debt,
  ).asRight();

  setUpAll(() {
    registerFallbackValue(ana);
    registerFallbackValue(lunch);
  });

  setUp(() {
    repository = MockMonetaryRecordRepository();
    addRecord = AddMonetaryRecordAndUpdateDebtor(repository: repository);
  });

  test('saves the record with the new balance and hands back the record with '
      'its new id, and the person', () async {
    when(() => repository.addMonetaryRecordAndUpdateDebtor(any(), any()))
        .thenAnswer((_) async => const Right(31));

    final result = await addRecord(monetaryRecord: lunch, recordDebtor: ana);

    final added = result.asRight();
    expect(added.record, lunch.withId(31));
    expect(
      added.debtor,
      ana.copyWith(totalDebt: const Money(cents: 12700)).asRight(),
    );
    verify(
      () => repository.addMonetaryRecordAndUpdateDebtor(lunch, added.debtor),
    ).called(1);
  });

  test('a payment comes off the balance', () async {
    final payment = PaymentRecord(
      id: null,
      amount: RecordAmount.create(const Money(cents: 9500)).asRight(),
      date: DateTime(2026, 12, 5),
      paymentMethod: PaymentMethod.pix,
    );
    when(() => repository.addMonetaryRecordAndUpdateDebtor(any(), any()))
        .thenAnswer((_) async => const Right(8));

    final result = await addRecord(monetaryRecord: payment, recordDebtor: ana);

    expect(result.asRight().record, payment.withId(8));
    expect(result.asRight().debtor.totalDebt, Money.zero);
  });

  test('passes on a failed save', () async {
    when(() => repository.addMonetaryRecordAndUpdateDebtor(any(), any()))
        .thenAnswer((_) async => const Left(DefaultFailure('disk full')));

    final result = await addRecord(monetaryRecord: lunch, recordDebtor: ana);

    expect(result.asLeft(), const DefaultFailure('disk full'));
  });
}
