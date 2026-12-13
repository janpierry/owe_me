import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/failures/debtor_failures.dart';
import 'package:owe_me/src/domain/use_cases/debtor/edit_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/debtor/remove_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/validation/failures/nickname_validation_failures.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/presentation/blocs/edit_person/edit_person_bloc.dart';

class MockEditDebtor extends Mock implements EditDebtor {}

class MockRemoveDebtor extends Mock implements RemoveDebtor {}

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockLoadDebtorMonetaryRecordHistory extends Mock
    implements LoadDebtorMonetaryRecordHistory {}

class MockLoadDebtorRecurringOweRecords extends Mock
    implements LoadDebtorRecurringOweRecords {}

void main() {
  final anaPaula = Debtor.create(
    id: 1,
    nickname: 'Ana Paula',
    totalDebt: const Money(cents: 9500),
  ).asRight();
  final bia = Debtor.create(id: 2, nickname: 'Bia').asRight();

  OweRecord lunch(int id) => OweRecord.create(
    id: id,
    amount: RecordAmount.create(const Money(cents: 2500)).asRight(),
    description: 'Almoço',
    date: DateTime(2026, 11, 10),
    oweType: OweType.debt,
  ).asRight();

  RecurringOweRecord streaming() => RecurringOweRecord.startingWith(
    firstRecord: lunch(1),
    debtorId: 1,
    occurrences: null,
  ).asRight();

  late MockEditDebtor editDebtor;
  late MockRemoveDebtor removeDebtor;
  late MockLoadDebtorMonetaryRecordHistory loadHistory;
  late MockLoadDebtorRecurringOweRecords loadRecurrences;
  late EditPersonBloc bloc;
  late List<EditPersonState> states;
  late StreamSubscription<EditPersonState> subscription;

  setUpAll(() {
    registerFallbackValue(anaPaula);
  });

  setUp(() {
    editDebtor = MockEditDebtor();
    removeDebtor = MockRemoveDebtor();
    loadHistory = MockLoadDebtorMonetaryRecordHistory();
    loadRecurrences = MockLoadDebtorRecurringOweRecords();
    final loadDebtors = MockLoadDebtors();

    when(() => loadDebtors()).thenAnswer((_) async => Right([anaPaula, bia]));
    when(() => loadHistory(anaPaula)).thenAnswer(
      (_) async =>
          Right<Failure, List<MonetaryRecord>>([lunch(7), lunch(8), lunch(9)]),
    );
    when(() => loadRecurrences(anaPaula)).thenAnswer(
      (_) async =>
          Right<Failure, List<RecurringOweRecord>>([streaming(), streaming()]),
    );
    // Saves the rename, unless another person has the nickname.
    when(() => editDebtor(debtor: any(named: 'debtor')))
        .thenAnswer((invocation) async {
          final person = invocation.namedArguments[#debtor] as Debtor;
          final taken = [anaPaula, bia].any(
            (saved) =>
                saved.id != person.id && saved.hasNickname(person.nickname),
          );
          return taken
              ? const Left(DebtorNicknameAlreadyExistsFailure())
              : const Right(null);
        });
    when(() => removeDebtor(debtor: any(named: 'debtor')))
        .thenAnswer((_) async => const Right(null));

    bloc = EditPersonBloc(
      editDebtor: editDebtor,
      removeDebtor: removeDebtor,
      loadDebtors: loadDebtors,
      loadDebtorMonetaryRecordHistory: loadHistory,
      loadDebtorRecurringOweRecords: loadRecurrences,
    );
    states = [];
    subscription = bloc.stream.listen(states.add);
  });

  tearDown(() async {
    await subscription.cancel();
    await bloc.close();
  });

  Future<void> start() async {
    bloc.add(EditPersonStarted(anaPaula));
    await pumpEventQueue();
  }

  Future<void> type(String nickname) async {
    bloc.add(EditPersonNicknameChanged(nickname));
    await pumpEventQueue();
  }

  Future<void> submit() async {
    bloc.add(const EditPersonSubmitted());
    await pumpEventQueue();
  }

  group('opening the sheet', () {
    test(
      'starts with the person nickname, valid and with no error shown',
      () async {
        await start();

        expect(bloc.state.nickname.value, 'Ana Paula');
        expect(bloc.state.nickname.failure, isNull);
        expect(bloc.state.nickname.showError, isFalse);
      },
    );

    test('counts the person records for the delete warning', () async {
      await start();

      expect(bloc.state.recordCount, 3);
    });

    test(
      'counts the person recurrences, active and ended, for the delete warning',
      () async {
        await start();

        expect(bloc.state.recurrenceCount, 2);
      },
    );

    test(
      'leaves the recurrence count unknown when they can not be loaded',
      () async {
        when(() => loadRecurrences(anaPaula))
            .thenAnswer((_) async => const Left(DefaultFailure('disk error')));

        await start();

        expect(bloc.state.recurrenceCount, isNull);
        expect(bloc.state.recordCount, 3);
      },
    );

    test(
      'leaves the count unknown when the records can not be loaded',
      () async {
        when(() => loadHistory(anaPaula))
            .thenAnswer((_) async => const Left(DefaultFailure('disk error')));

        await start();

        expect(bloc.state.recordCount, isNull);
      },
    );
  });

  group('renaming', () {
    setUp(start);

    test(
      'clearing the field shows the empty nickname failure right away',
      () async {
        await type('');

        expect(bloc.state.nickname.failure, isA<NicknameEmptyFailure>());
        expect(bloc.state.nickname.showError, isTrue);
      },
    );

    test('an invalid nickname shows its failure and saves nothing', () async {
      await type('   ');
      await submit();

      expect(bloc.state.nickname.failure, isA<NicknameEmptyFailure>());
      expect(bloc.state.status, EditPersonStatus.editing);
      verifyNever(() => editDebtor(debtor: any(named: 'debtor')));
    });

    test('a new nickname saves the person without surrounding spaces and ends saved with them', () async {
      await type(' Ana ');
      await submit();

      final renamed = anaPaula.copyWith(nickname: 'Ana').asRight();
      expect(bloc.state.status, EditPersonStatus.saved);
      expect(bloc.state.savedPerson, renamed);
      verify(() => editDebtor(debtor: renamed)).called(1);
    });

    test('keeping the same nickname closes without saving', () async {
      await type('Ana Paula ');
      await submit();

      expect(bloc.state.status, EditPersonStatus.unchanged);
      verifyNever(() => editDebtor(debtor: any(named: 'debtor')));
    });

    test('changing only the case of the own nickname saves it', () async {
      await type('ana paula');
      await submit();

      expect(bloc.state.status, EditPersonStatus.saved);
      expect(bloc.state.savedPerson?.nickname, 'ana paula');
    });

    test('an unexpected failure ends in saveFailed', () async {
      when(() => editDebtor(debtor: any(named: 'debtor')))
          .thenAnswer((_) async => const Left(DefaultFailure('disk full')));
      await type('Ana');
      await submit();

      expect(bloc.state.status, EditPersonStatus.saveFailed);
    });
  });

  group('duplicate nickname', () {
    setUp(start);

    test(
      'a nickname another person has, in any case, points to that person',
      () async {
        await type('BIA');
        await submit();

        expect(bloc.state.nicknameTakenBy, bia);
        expect(bloc.state.status, EditPersonStatus.editing);
        expect(bloc.state.savedPerson, isNull);
      },
    );

    test('typing again clears the duplicate', () async {
      await type('BIA');
      await submit();

      await type('Bianca');

      expect(bloc.state.nicknameTakenBy, isNull);
    });
  });

  group('deleting', () {
    setUp(start);

    test('confirming deletes the person and ends deleted', () async {
      states.clear();
      bloc.add(const EditPersonDeleteConfirmed());
      await pumpEventQueue();

      expect(states.map((state) => state.status), [
        EditPersonStatus.deleting,
        EditPersonStatus.deleted,
      ]);
      verify(() => removeDebtor(debtor: anaPaula)).called(1);
    });

    test('a failure ends in deleteFailed', () async {
      when(() => removeDebtor(debtor: any(named: 'debtor')))
          .thenAnswer((_) async => const Left(DefaultFailure('disk full')));

      bloc.add(const EditPersonDeleteConfirmed());
      await pumpEventQueue();

      expect(bloc.state.status, EditPersonStatus.deleteFailed);
    });
  });
}
