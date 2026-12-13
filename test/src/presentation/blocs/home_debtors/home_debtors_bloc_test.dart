import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/presentation/blocs/home_debtors/home_debtors_bloc.dart';
import 'package:owe_me/src/presentation/models/home_summary.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_flow_result.dart';

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockRemoveMonetaryRecordAndUpdateDebtor extends Mock
    implements RemoveMonetaryRecordAndUpdateDebtor {}

void main() {
  Debtor person(int id, String nickname, {int cents = 0}) => Debtor.create(
    id: id,
    nickname: nickname,
    totalDebt: Money(cents: cents),
  ).asRight();

  final ana = person(1, 'Ana');
  final julia = person(2, 'Júlia');

  late MockLoadDebtors loadDebtors;
  late MockRemoveMonetaryRecordAndUpdateDebtor removeRecord;
  late HomeDebtorsBloc bloc;

  setUp(() {
    loadDebtors = MockLoadDebtors();
    removeRecord = MockRemoveMonetaryRecordAndUpdateDebtor();
    when(() => loadDebtors()).thenAnswer((_) async => Right([ana]));
    bloc = HomeDebtorsBloc(
      loadDebtors: loadDebtors,
      removeMonetaryRecordAndUpdateDebtor: removeRecord,
    );
  });

  tearDown(() => bloc.close());

  /// Loads [people] and returns the state the bloc settles on.
  Future<HomeDebtorsLoaded> load(List<Debtor> people) async {
    when(() => loadDebtors()).thenAnswer((_) async => Right(people));
    bloc.add(HomeLoadDebtorsRequested());
    await pumpEventQueue();
    return bloc.state as HomeDebtorsLoaded;
  }

  group('HomeLoadDebtorsRequested', () {
    test('When loading, it emits loading and then the people', () async {
      final states = expectLater(
        bloc.stream,
        emitsInOrder([
          HomeDebtorsLoading(),
          isA<HomeDebtorsLoaded>().having((state) => state.debtors, 'debtors', [
            ana,
          ]),
        ]),
      );
      bloc.add(HomeLoadDebtorsRequested());

      await states;
    });

    test('When loading fails, it emits an error', () async {
      when(() => loadDebtors())
          .thenAnswer((_) async => const Left(DefaultFailure()));

      final states = expectLater(
        bloc.stream,
        emitsInOrder([HomeDebtorsLoading(), HomeDebtorsError()]),
      );
      bloc.add(HomeLoadDebtorsRequested());

      await states;
    });

    test(
      'When loading again after an error (Tentar de novo), it lists the people',
      () async {
        when(() => loadDebtors())
            .thenAnswer((_) async => const Left(DefaultFailure()));
        bloc.add(HomeLoadDebtorsRequested());
        await pumpEventQueue();
        expect(bloc.state, HomeDebtorsError());

        final state = await load([ana]);

        expect(state.debtors, [ana]);
      },
    );

    test('When loading again with the people listed (back on Home), it keeps '
        'them on screen until the new ones arrive', () async {
      await load([ana]);
      final updatedAna = person(1, 'Ana', cents: 3200);
      when(() => loadDebtors()).thenAnswer((_) async => Right([updatedAna]));

      final states = <HomeDebtorsState>[];
      final subscription = bloc.stream.listen(states.add);
      bloc.add(HomeLoadDebtorsRequested());
      await pumpEventQueue();
      await subscription.cancel();

      expect(states, [
        isA<HomeDebtorsLoaded>().having((state) => state.debtors, 'debtors', [
          updatedAna,
        ]),
      ]);
    });
  });

  group('the totals', () {
    test('With mixed balances, "te devem" sums the positive ones and "você deve" the negative ones, as a magnitude', () async {
      final state = await load([
        person(1, 'Tio Carlos', cents: 120000),
        person(2, 'Ana Paula', cents: 9500),
        person(3, 'Marcos', cents: -8000),
        person(4, 'Bia'),
      ]);

      expect(
        state.summary,
        const HomeSummary(
          owedToMe: Money(cents: 129500),
          peopleWhoOweMe: 2,
          iOwe: Money(cents: 8000),
          peopleIOwe: 1,
        ),
      );
    });

    test('With several people you owe, it adds up all of them', () async {
      final state = await load([
        person(1, 'Marcos', cents: -8000),
        person(2, 'Lia', cents: -2050),
      ]);

      expect(state.summary.iOwe, const Money(cents: 10050));
      expect(state.summary.peopleIOwe, 2);
    });

    test('When nobody owes you, "te devem" is zero with no people', () async {
      final state = await load([person(1, 'Marcos', cents: -8000)]);

      expect(state.summary.owedToMe, Money.zero);
      expect(state.summary.peopleWhoOweMe, 0);
      expect(state.summary.iOwe, const Money(cents: 8000));
      expect(state.summary.peopleIOwe, 1);
    });

    test('When you owe nobody, "você deve" is zero with no people', () async {
      final state = await load([person(1, 'Ana Paula', cents: 9500)]);

      expect(state.summary.owedToMe, const Money(cents: 9500));
      expect(state.summary.peopleWhoOweMe, 1);
      expect(state.summary.iOwe, Money.zero);
      expect(state.summary.peopleIOwe, 0);
    });

    test('Settled people count on neither side', () async {
      final state = await load([person(1, 'Bia'), person(2, 'Leo')]);

      expect(
        state.summary,
        const HomeSummary(
          owedToMe: Money.zero,
          peopleWhoOweMe: 0,
          iOwe: Money.zero,
          peopleIOwe: 0,
        ),
      );
    });

    test('With no people, both sides are zero', () async {
      final state = await load([]);

      expect(state.summary.owedToMe, Money.zero);
      expect(state.summary.peopleWhoOweMe, 0);
      expect(state.summary.iOwe, Money.zero);
      expect(state.summary.peopleIOwe, 0);
    });
  });

  group('the order of the list', () {
    test('lists who owes you from the largest balance, then whom you owe from the largest debt, then the settled', () async {
      final bia = person(1, 'Bia');
      final marcos = person(2, 'Marcos', cents: -8000);
      final ana = person(3, 'Ana Paula', cents: 9500);
      final lia = person(4, 'Lia', cents: -12000);
      final carlos = person(5, 'Tio Carlos', cents: 120000);

      final state = await load([bia, marcos, ana, lia, carlos]);

      expect(state.debtors, [carlos, ana, lia, marcos, bia]);
    });

    test('keeps the database order between equal balances', () async {
      final leo = person(1, 'Leo');
      final bia = person(2, 'Bia');
      final rui = person(3, 'Rui', cents: 500);
      final eva = person(4, 'Eva', cents: 500);

      final state = await load([leo, bia, rui, eva]);

      expect(state.debtors, [rui, eva, leo, bia]);
    });
  });

  group('HomeDebtorAdded', () {
    test('When a person is added from the sheet, it lists them last without loading again', () async {
      bloc.add(HomeLoadDebtorsRequested());
      await pumpEventQueue();

      final states = expectLater(
        bloc.stream,
        emits(
          isA<HomeDebtorsLoaded>().having((state) => state.debtors, 'debtors', [
            ana,
            julia,
          ]),
        ),
      );
      bloc.add(HomeDebtorAdded(debtor: julia));

      await states;
      verify(() => loadDebtors()).called(1);
    });

    test(
      'A person the reload on coming back already listed is not listed twice',
      () async {
        await load([ana, julia]);
        final states = <HomeDebtorsState>[];
        final subscription = bloc.stream.listen(states.add);
        addTearDown(subscription.cancel);

        bloc.add(HomeDebtorAdded(debtor: julia));
        await pumpEventQueue();

        expect(states, isEmpty);
        expect((bloc.state as HomeDebtorsLoaded).debtors, [ana, julia]);
      },
    );

    test('When a person is added to an empty Home, it lists them', () async {
      await load([]);

      final states = expectLater(
        bloc.stream,
        emits(
          isA<HomeDebtorsLoaded>().having((state) => state.debtors, 'debtors', [
            julia,
          ]),
        ),
      );
      bloc.add(HomeDebtorAdded(debtor: julia));

      await states;
    });

    test('A new person, with nothing owed, goes after the people with a balance and leaves the totals as they were', () async {
      final marcos = person(1, 'Marcos', cents: -8000);
      final before = await load([marcos]);

      bloc.add(HomeDebtorAdded(debtor: julia));
      await pumpEventQueue();
      final after = bloc.state as HomeDebtorsLoaded;

      expect(after.debtors, [marcos, julia]);
      expect(after.summary, before.summary);
    });
  });

  group('HomeRecordSaveUndoRequested', () {
    // Almoço, R\$ 32,00, just saved from Home for Ana: her balance went from
    // R\$ 95,00 to R\$ 127,00.
    final lunch = OweRecord.create(
      id: 41,
      amount: RecordAmount.create(const Money(cents: 3200)).asRight(),
      description: 'Almoço',
      date: DateTime(2026, 12, 13),
      oweType: OweType.debt,
    ).asRight();
    final anaAfterSave = person(1, 'Ana', cents: 12700);
    final anaBeforeSave = person(1, 'Ana', cents: 9500);
    final saved = RecordAdded(record: lunch, debtor: anaAfterSave);

    setUpAll(() {
      registerFallbackValue(lunch);
      registerFallbackValue(ana);
    });

    test(
      '"Desfazer" deletes the record just saved and lists the people with the '
      'balance from before',
      () async {
        when(
          () => removeRecord(
            monetaryRecord: any(named: 'monetaryRecord'),
            recordDebtor: any(named: 'recordDebtor'),
          ),
        ).thenAnswer((_) async => Right(anaBeforeSave));
        await load([anaAfterSave, julia]);
        when(() => loadDebtors())
            .thenAnswer((_) async => Right([anaBeforeSave, julia]));

        bloc.add(HomeRecordSaveUndoRequested(saved: saved));
        await pumpEventQueue();

        verify(
          () => removeRecord(monetaryRecord: lunch, recordDebtor: anaAfterSave),
        ).called(1);
        final state = bloc.state as HomeDebtorsLoaded;
        expect(state.debtors, [anaBeforeSave, julia]);
        expect(state.summary.owedToMe, const Money(cents: 9500));
      },
    );

    test(
      'When deleting fails, it says so once and the list stays as it was',
      () async {
        when(
          () => removeRecord(
            monetaryRecord: any(named: 'monetaryRecord'),
            recordDebtor: any(named: 'recordDebtor'),
          ),
        ).thenAnswer((_) async => const Left(DefaultFailure()));
        final before = await load([anaAfterSave, julia]);

        final states = expectLater(
          bloc.stream,
          emitsInOrder([HomeRecordUndoFailed(), before]),
        );
        bloc.add(HomeRecordSaveUndoRequested(saved: saved));

        await states;
        verify(() => loadDebtors()).called(1);
      },
    );
  });
}
