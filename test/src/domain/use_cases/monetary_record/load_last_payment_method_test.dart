import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/repositories/monetary_record_repository.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_last_payment_method.dart';

class MockMonetaryRecordRepository extends Mock
    implements MonetaryRecordRepository {}

void main() {
  late MockMonetaryRecordRepository repository;
  late LoadLastPaymentMethod useCase;

  setUp(() {
    repository = MockMonetaryRecordRepository();
    useCase = LoadLastPaymentMethod(repository: repository);
  });

  test('returns the method of the latest payment', () async {
    when(() => repository.loadLastPaymentMethod())
        .thenAnswer((_) async => const Right(PaymentMethod.pix));

    expect(await useCase(), const Right(PaymentMethod.pix));
  });

  test('returns null before the first payment', () async {
    when(() => repository.loadLastPaymentMethod())
        .thenAnswer((_) async => const Right(null));

    expect(await useCase(), const Right<Failure, PaymentMethod?>(null));
  });

  test('passes a failure on', () async {
    const failure = DefaultFailure('database is locked');
    when(() => repository.loadLastPaymentMethod())
        .thenAnswer((_) async => const Left(failure));

    expect(await useCase(), const Left(failure));
  });
}
