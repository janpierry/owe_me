import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/error/failures/mapping_failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/data/data_sources/monetary_record_data_source.dart';
import 'package:owe_me/src/data/models/monetary_record_model.dart';
import 'package:owe_me/src/data/repositories/monetary_record_repository_impl.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';

class MockMonetaryRecordDataSource extends Mock
    implements MonetaryRecordDataSource {}

void main() {
  late MockMonetaryRecordDataSource dataSource;
  late MonetaryRecordRepositoryImpl repository;

  PaymentRecordModel payment({String type = 'cash', int cents = 9500}) {
    return PaymentRecordModel(
      id: 9,
      debtorId: 2,
      amountInCents: cents,
      date: '2026-12-10T09:30:00.000',
      paymentType: type,
    );
  }

  setUp(() {
    dataSource = MockMonetaryRecordDataSource();
    repository = MonetaryRecordRepositoryImpl(
      monetaryRecordDataSource: dataSource,
    );
  });

  group('loadLastPaymentMethod', () {
    test('is the method of the latest payment', () async {
      when(() => dataSource.queryLatestPaymentRecord())
          .thenAnswer((_) async => payment(type: 'cash'));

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
          .thenAnswer((_) async => payment(cents: 0));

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
}
