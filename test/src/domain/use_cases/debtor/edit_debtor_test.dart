import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/failures/debtor_failures.dart';
import 'package:owe_me/src/domain/repositories/debtor_repository.dart';
import 'package:owe_me/src/domain/use_cases/debtor/edit_debtor.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';

class MockDebtorRepository extends Mock implements DebtorRepository {}

void main() {
  late MockDebtorRepository repository;
  late EditDebtor editDebtor;

  final anaPaula = Debtor.create(
    id: 1,
    nickname: 'Ana Paula',
    totalDebt: const Money(cents: 9500),
  ).asRight();
  final bia = Debtor.create(id: 2, nickname: 'Bia').asRight();

  setUpAll(() {
    registerFallbackValue(anaPaula);
  });

  setUp(() {
    repository = MockDebtorRepository();
    editDebtor = EditDebtor(repository: repository);

    // Stands in for the debtors table, which holds Ana Paula and Bia: the
    // repository answers the way the real one does, through
    // Debtor.nicknamesMatch.
    when(
      () => repository.nicknameExists(
        any(),
        excludingId: any(named: 'excludingId'),
      ),
    ).thenAnswer((invocation) async {
      final nickname = invocation.positionalArguments.single as String;
      final excludingId = invocation.namedArguments[#excludingId] as int?;
      final taken = [anaPaula, bia].any(
        (person) => person.id != excludingId && person.hasNickname(nickname),
      );
      return Right(taken);
    });
    when(() => repository.editDebtor(any()))
        .thenAnswer((_) async => const Right(null));
  });

  test('When the new nickname is free, it saves the debtor', () async {
    final renamed = anaPaula.copyWith(nickname: 'Ana').asRight();

    final result = await editDebtor(debtor: renamed);

    expect(result.isRight(), isTrue);
    verify(() => repository.editDebtor(renamed)).called(1);
  });

  test('When another debtor has the new nickname, it fails with DebtorNicknameAlreadyExistsFailure and does not save', () async {
    final renamed = anaPaula.copyWith(nickname: 'Bia').asRight();

    final result = await editDebtor(debtor: renamed);

    expect(result.asLeft(), isA<DebtorNicknameAlreadyExistsFailure>());
    verifyNever(() => repository.editDebtor(any()));
  });

  test('When the new nickname differs from another debtor only in case and spaces, it is still a duplicate', () async {
    final renamed = anaPaula.copyWith(nickname: '  bIA ').asRight();

    final result = await editDebtor(debtor: renamed);

    expect(result.asLeft(), isA<DebtorNicknameAlreadyExistsFailure>());
    verifyNever(() => repository.editDebtor(any()));
  });

  test('When the debtor keeps their own nickname, it saves', () async {
    final result = await editDebtor(debtor: anaPaula);

    expect(result.isRight(), isTrue);
    verify(() => repository.editDebtor(anaPaula)).called(1);
  });

  test(
    'When the debtor only changes the case of their own nickname, it saves',
    () async {
      final renamed = anaPaula.copyWith(nickname: 'ana paula').asRight();

      final result = await editDebtor(debtor: renamed);

      expect(result.isRight(), isTrue);
      verify(() => repository.editDebtor(renamed)).called(1);
    },
  );

  test(
    'It leaves the debtor being edited out of the duplicate check',
    () async {
      await editDebtor(debtor: anaPaula);

      verify(() => repository.nicknameExists('Ana Paula', excludingId: 1))
          .called(1);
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

      final result = await editDebtor(debtor: anaPaula);

      expect(result, const Left(failure));
      verifyNever(() => repository.editDebtor(any()));
    },
  );
}
