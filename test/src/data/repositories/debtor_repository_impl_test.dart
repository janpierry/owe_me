import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/data/data_sources/debtor_data_source.dart';
import 'package:owe_me/src/data/repositories/debtor_repository_impl.dart';

class MockDebtorDataSource extends Mock implements DebtorDataSource {}

void main() {
  late MockDebtorDataSource dataSource;
  late DebtorRepositoryImpl repository;

  setUp(() {
    dataSource = MockDebtorDataSource();
    repository = DebtorRepositoryImpl(debtorDataSource: dataSource);
  });

  group('nicknameExists', () {
    test(
      'returns what the data source answers, with the excluded id passed on',
      () async {
        when(() => dataSource.nicknameExists('Ana', excludingId: 3))
            .thenAnswer((_) async => true);

        final result = await repository.nicknameExists('Ana', excludingId: 3);

        expect(result, const Right(true));
      },
    );

    test('wraps a data source exception in a Failure', () async {
      when(
        () => dataSource.nicknameExists(
          any(),
          excludingId: any(named: 'excludingId'),
        ),
      ).thenThrow(Exception('database is locked'));

      final result = await repository.nicknameExists('Ana');

      expect(result.asLeft(), isA<DefaultFailure>());
    });
  });
}
