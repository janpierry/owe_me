import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/failures/debtor_failures.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/validation/failures/nickname_validation_failures.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/blocs/new_person/new_person_bloc.dart';

class MockAddDebtor extends Mock implements AddDebtor {}

class MockLoadDebtors extends Mock implements LoadDebtors {}

void main() {
  final anaPaula = Debtor.create(
    id: 1,
    nickname: 'Ana Paula',
    totalDebt: const Money(cents: 9500),
  ).asRight();
  final bia = Debtor.create(id: 2, nickname: 'Bia').asRight();

  late MockAddDebtor addDebtor;
  late NewPersonBloc bloc;
  late List<NewPersonState> states;
  late StreamSubscription<NewPersonState> subscription;

  setUpAll(() {
    registerFallbackValue(anaPaula);
  });

  setUp(() {
    addDebtor = MockAddDebtor();
    final loadDebtors = MockLoadDebtors();
    when(() => loadDebtors()).thenAnswer((_) async => Right([bia, anaPaula]));
    // Saves the person with the next id, unless the nickname is taken.
    when(() => addDebtor(debtor: any(named: 'debtor'))).thenAnswer((
      invocation,
    ) async {
      final person = invocation.namedArguments[#debtor] as Debtor;
      if ([bia, anaPaula].any((saved) => saved.hasNickname(person.nickname))) {
        return const Left(DebtorNicknameAlreadyExistsFailure());
      }
      return Right(person.copyWith(id: 3).asRight());
    });

    bloc = NewPersonBloc(addDebtor: addDebtor, loadDebtors: loadDebtors);
    states = [];
    subscription = bloc.stream.listen(states.add);
  });

  tearDown(() async {
    await subscription.cancel();
    await bloc.close();
  });

  Future<void> type(String nickname) async {
    bloc.add(NewPersonNicknameChanged(nickname));
    await pumpEventQueue();
  }

  Future<void> submit() async {
    bloc.add(const NewPersonSubmitted());
    await pumpEventQueue();
  }

  group('live validation', () {
    test('starts with an empty nickname and no error shown', () {
      expect(bloc.state.nickname.value, isEmpty);
      expect(bloc.state.nickname.showError, isFalse);
      expect(bloc.state.status, NewPersonStatus.editing);
    });

    test('a valid nickname has no failure', () async {
      await type('Júlia');

      expect(bloc.state.nickname.value, 'Júlia');
      expect(bloc.state.nickname.failure, isNull);
    });

    test(
      'clearing the field shows the empty nickname failure right away',
      () async {
        await type('J');
        await type('');

        expect(bloc.state.nickname.failure, isA<NicknameEmptyFailure>());
        expect(bloc.state.nickname.showError, isTrue);
      },
    );

    test('a nickname over the limit shows the limit failure', () async {
      await type('a' * 51);

      expect(bloc.state.nickname.failure, isA<NicknameExceedsLimitFailure>());
      expect(bloc.state.nickname.showError, isTrue);
    });
  });

  group('submitting', () {
    test('an empty nickname shows its failure and saves nothing', () async {
      await submit();

      expect(bloc.state.nickname.failure, isA<NicknameEmptyFailure>());
      expect(bloc.state.nickname.showError, isTrue);
      expect(bloc.state.status, NewPersonStatus.editing);
      verifyNever(() => addDebtor(debtor: any(named: 'debtor')));
    });

    test('a valid nickname saves the person without surrounding spaces and ends saved with them', () async {
      await type('  Júlia ');
      await submit();

      final saved = Debtor.create(id: 3, nickname: 'Júlia').asRight();
      expect(states.map((state) => state.status), [
        NewPersonStatus.editing,
        NewPersonStatus.saving,
        NewPersonStatus.saved,
      ]);
      expect(bloc.state.savedPerson, saved);
      verify(
        () => addDebtor(debtor: Debtor.create(nickname: 'Júlia').asRight()),
      ).called(1);
    });

    test('a second submit while saving is dropped', () async {
      final saving = Completer<Either<Failure, Debtor>>();
      when(() => addDebtor(debtor: any(named: 'debtor')))
          .thenAnswer((_) => saving.future);
      await type('Júlia');

      bloc
        ..add(const NewPersonSubmitted())
        ..add(const NewPersonSubmitted());
      await pumpEventQueue();
      saving.complete(Right(Debtor.create(id: 3, nickname: 'Júlia').asRight()));
      await pumpEventQueue();

      verify(() => addDebtor(debtor: any(named: 'debtor'))).called(1);
    });

    test('an unexpected failure ends in saveFailed', () async {
      when(() => addDebtor(debtor: any(named: 'debtor')))
          .thenAnswer((_) async => const Left(DefaultFailure('disk full')));
      await type('Júlia');
      await submit();

      expect(bloc.state.status, NewPersonStatus.saveFailed);
      expect(bloc.state.savedPerson, isNull);
    });

    test('typing after a failed save goes back to editing', () async {
      when(() => addDebtor(debtor: any(named: 'debtor')))
          .thenAnswer((_) async => const Left(DefaultFailure('disk full')));
      await type('Júlia');
      await submit();

      await type('Júlia M');

      expect(bloc.state.status, NewPersonStatus.editing);
    });
  });

  group('duplicate nickname', () {
    test(
      'a taken nickname, in any case, points to the person who has it',
      () async {
        await type('ana paula');
        await submit();

        expect(bloc.state.nicknameTakenBy, anaPaula);
        expect(bloc.state.status, NewPersonStatus.editing);
        expect(bloc.state.savedPerson, isNull);
      },
    );

    test('typing again clears the duplicate', () async {
      await type('ana paula');
      await submit();

      await type('ana paula s');

      expect(bloc.state.nicknameTakenBy, isNull);
    });

    test(
      '"Usar outro apelido" clears the duplicate and keeps the text',
      () async {
        await type('ana paula');
        await submit();

        bloc.add(const NewPersonDuplicateDismissed());
        await pumpEventQueue();

        expect(bloc.state.nicknameTakenBy, isNull);
        expect(bloc.state.nickname.value, 'ana paula');
      },
    );

    test('when the person who has the nickname can not be found, it ends in saveFailed', () async {
      when(() => addDebtor(debtor: any(named: 'debtor'))).thenAnswer(
        (_) async => const Left(DebtorNicknameAlreadyExistsFailure()),
      );
      await type('Carla');
      await submit();

      expect(bloc.state.nicknameTakenBy, isNull);
      expect(bloc.state.status, NewPersonStatus.saveFailed);
    });
  });
}
