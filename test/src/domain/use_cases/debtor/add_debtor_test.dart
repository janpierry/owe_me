import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/failures/debtor_failures.dart';
import 'package:owe_me/src/domain/repositories/debtor_repository.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';

class MockDebtorRepository extends Mock implements DebtorRepository {}

void main() {
  late MockDebtorRepository repository;
  late AddDebtor addDebtor;

  final anaPaula = Debtor.create(id: 1, nickname: 'Ana Paula').asRight();

  setUpAll(() {
    registerFallbackValue(anaPaula);
  });

  setUp(() {
    repository = MockDebtorRepository();
    addDebtor = AddDebtor(repository: repository);

    // Stands in for the debtors table, which holds Ana Paula: the repository
    // answers the way the real one does, through Debtor.nicknamesMatch.
    when(
      () => repository.nicknameExists(
        any(),
        excludingId: any(named: 'excludingId'),
      ),
    ).thenAnswer((invocation) async {
      final nickname = invocation.positionalArguments.single as String;
      final excludingId = invocation.namedArguments[#excludingId] as int?;
      final taken = [anaPaula].any(
        (person) => person.id != excludingId && person.hasNickname(nickname),
      );
      return Right(taken);
    });
    when(() => repository.addDebtor(any())).thenAnswer(
      (invocation) async => Right(
        (invocation.positionalArguments.single as Debtor)
            .copyWith(id: 2)
            .asRight(),
      ),
    );
  });

  test(
    'When the nickname is free, it saves the debtor and returns it with its id',
    () async {
      final julia = Debtor.create(nickname: 'Júlia').asRight();

      final result = await addDebtor(debtor: julia);

      expect(result, Right(julia.copyWith(id: 2).asRight()));
      verify(() => repository.addDebtor(julia)).called(1);
    },
  );

  test('When another debtor has the same nickname, it fails with DebtorNicknameAlreadyExistsFailure and does not save', () async {
    final result = await addDebtor(
      debtor: Debtor.create(nickname: 'Ana Paula').asRight(),
    );

    expect(result.asLeft(), isA<DebtorNicknameAlreadyExistsFailure>());
    verifyNever(() => repository.addDebtor(any()));
  });

  test('When the nickname differs only in case and surrounding spaces, it is still a duplicate', () async {
    final result = await addDebtor(
      debtor: Debtor.create(nickname: ' ana PAULA ').asRight(),
    );

    expect(result.asLeft(), isA<DebtorNicknameAlreadyExistsFailure>());
    verifyNever(() => repository.addDebtor(any()));
  });

  test(
    'It checks every saved debtor, since a new one has no id to exclude',
    () async {
      final julia = Debtor.create(nickname: 'Júlia').asRight();

      await addDebtor(debtor: julia);

      verify(() => repository.nicknameExists('Júlia')).called(1);
    },
  );

  test(
    'When the duplicate check fails, it returns that failure and does not save',
    () async {
      const failure = DefaultFailure('database is locked');
      when(
        () => repository.nicknameExists(
          any(),
          excludingId: any(named: 'excludingId'),
        ),
      ).thenAnswer((_) async => const Left(failure));

      final result = await addDebtor(
        debtor: Debtor.create(nickname: 'Júlia').asRight(),
      );

      expect(result, const Left(failure));
      verifyNever(() => repository.addDebtor(any()));
    },
  );
}
