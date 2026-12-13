import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/add_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/edit_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/blocs/debtor/debtor_bloc.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_flow_result.dart';

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockLoadDebtorMonetaryRecordHistory extends Mock
    implements LoadDebtorMonetaryRecordHistory {}

class MockLoadDebtorRecurringOweRecords extends Mock
    implements LoadDebtorRecurringOweRecords {}

class MockAddMonetaryRecordAndUpdateDebtor extends Mock
    implements AddMonetaryRecordAndUpdateDebtor {}

class MockEditMonetaryRecordAndUpdateDebtor extends Mock
    implements EditMonetaryRecordAndUpdateDebtor {}

class MockRemoveMonetaryRecordAndUpdateDebtor extends Mock
    implements RemoveMonetaryRecordAndUpdateDebtor {}

void main() {
  final ana = Debtor.create(
    id: 1,
    nickname: 'Ana',
    totalDebt: const Money(cents: 2500),
  ).asRight();

  final lunch = OweRecord.create(
    id: 7,
    amount: RecordAmount.create(const Money(cents: 2500)).asRight(),
    description: 'Almoço',
    date: DateTime(2026, 10, 9),
    oweType: OweType.debt,
  ).asRight();

  final october = YearMonth(2026, 10);
  final june = YearMonth(2026, 6);

  late MockLoadDebtors loadDebtors;
  late MockLoadDebtorMonetaryRecordHistory loadHistory;
  late MockLoadDebtorRecurringOweRecords loadRecurrences;
  late MockAddMonetaryRecordAndUpdateDebtor addRecord;
  late MockEditMonetaryRecordAndUpdateDebtor editRecord;
  late MockRemoveMonetaryRecordAndUpdateDebtor removeRecord;
  late DebtorBloc bloc;

  setUpAll(() {
    registerFallbackValue(ana);
    registerFallbackValue(lunch);
  });

  setUp(() {
    loadDebtors = MockLoadDebtors();
    loadHistory = MockLoadDebtorMonetaryRecordHistory();
    loadRecurrences = MockLoadDebtorRecurringOweRecords();
    when(() => loadRecurrences(any())).thenAnswer((_) async => const Right([]));
    addRecord = MockAddMonetaryRecordAndUpdateDebtor();
    editRecord = MockEditMonetaryRecordAndUpdateDebtor();
    removeRecord = MockRemoveMonetaryRecordAndUpdateDebtor();
    when(() => loadHistory(any())).thenAnswer((_) async => Right([lunch]));
    when(() => loadDebtors()).thenAnswer((_) async => Right([ana]));
    bloc = DebtorBloc(
      loadDebtors: loadDebtors,
      loadDebtorMonetaryRecordHistory: loadHistory,
      loadDebtorRecurringOweRecords: loadRecurrences,
      addMonetaryRecordAndUpdateDebtor: addRecord,
      editMonetaryRecordAndUpdateDebtor: editRecord,
      removeMonetaryRecordAndUpdateDebtor: removeRecord,
    );
  });

  tearDown(() => bloc.close());

  Future<void> openAnasPage() async {
    bloc.add(DebtorPageInitialized(debtor: ana));
    await pumpEventQueue();
  }

  group('DebtorPageInitialized', () {
    test(
      'It shows the person, then loads their history with no month expanded',
      () async {
        final states = expectLater(
          bloc.stream,
          emitsInOrder([
            const DebtorPageLoading(),
            DebtorPageLoaded(debtor: ana),
            DebtorMonetaryRecordHistoryLoading(),
            DebtorMonetaryRecordHistoryLoaded(
              monetaryRecordHistory: [lunch],
              debtor: ana,
            ),
          ]),
        );
        bloc.add(DebtorPageInitialized(debtor: ana));

        await states;
        expect(
          (bloc.state as DebtorMonetaryRecordHistoryLoaded).expandedMonths,
          isEmpty,
        );
      },
    );

    group('the person\'s recurrences come with the history', () {
      final streaming = RecurringOweRecord.create(
        id: 3,
        debtorId: 1,
        oweType: OweType.debt,
        amount: RecordAmount.create(const Money(cents: 1500)).asRight(),
        description: 'Streaming',
        rule: RecurrenceRule.create(
          startDate: DateTime(2026, 10, 10),
          dayOfMonth: 10,
          occurrences: null,
        ).asRight(),
      ).asRight();

      test('with the records', () async {
        when(() => loadRecurrences(any()))
            .thenAnswer((_) async => Right([streaming]));

        await openAnasPage();

        expect(
          bloc.state,
          DebtorMonetaryRecordHistoryLoaded(
            monetaryRecordHistory: [lunch],
            debtor: ana,
            recurrences: [streaming],
          ),
        );
      });

      test(
        'with no records left, since their records can all be deleted',
        () async {
          when(() => loadHistory(any()))
              .thenAnswer((_) async => const Right([]));
          when(() => loadRecurrences(any()))
              .thenAnswer((_) async => Right([streaming]));

          await openAnasPage();

          expect(
            bloc.state,
            DebtorMonetaryRecordHistoryEmpty(recurrences: [streaming]),
          );
        },
      );

      test(
        'when they can\'t be loaded, the history shows without them',
        () async {
          when(() => loadRecurrences(any()))
              .thenAnswer((_) async => const Left(DefaultFailure('boom')));

          await openAnasPage();

          expect(
            bloc.state,
            DebtorMonetaryRecordHistoryLoaded(
              monetaryRecordHistory: [lunch],
              debtor: ana,
            ),
          );
        },
      );
    });

    test('With no records, the history is empty', () async {
      when(() => loadHistory(any())).thenAnswer((_) async => const Right([]));

      await openAnasPage();

      expect(bloc.state, DebtorMonetaryRecordHistoryEmpty());
    });

    test('When loading fails, the history says so', () async {
      when(() => loadHistory(any()))
          .thenAnswer((_) async => const Left(DefaultFailure('boom')));

      await openAnasPage();

      expect(
        bloc.state,
        const DebtorMonetaryRecordHistoryError(message: 'boom'),
      );
    });
  });

  group('DebtorRefreshRequested, after recurring records were created in '
      'the background', () {
    // The Streaming of December was created on resume: R\$ 15,00 more.
    final streaming = OweRecord.create(
      id: 8,
      amount: RecordAmount.create(const Money(cents: 1500)).asRight(),
      description: 'Streaming',
      date: DateTime(2026, 12, 10),
      oweType: OweType.debt,
      recurrenceId: 3,
      recurrencePeriod: YearMonth(2026, 12),
    ).asRight();
    final anaWithStreaming = ana
        .copyWith(totalDebt: const Money(cents: 4000))
        .asRight();
    final bia = Debtor.create(id: 2, nickname: 'Bia').asRight();

    test('It reads the person again for their new balance, then their '
        'history, without showing a loading state', () async {
      await openAnasPage();
      when(() => loadDebtors())
          .thenAnswer((_) async => Right([bia, anaWithStreaming]));
      when(() => loadHistory(any()))
          .thenAnswer((_) async => Right([streaming, lunch]));

      final states = expectLater(
        bloc.stream,
        emitsInOrder([
          DebtorPageLoaded(debtor: anaWithStreaming),
          DebtorMonetaryRecordHistoryLoaded(
            monetaryRecordHistory: [streaming, lunch],
            debtor: anaWithStreaming,
          ),
        ]),
      );
      bloc.add(const DebtorRefreshRequested());

      await states;
      verify(() => loadHistory(anaWithStreaming)).called(1);
    });

    test('It keeps the expanded months', () async {
      await openAnasPage();
      bloc.add(DebtorHistoryMonthToggled(month: october));
      await pumpEventQueue();

      bloc.add(const DebtorRefreshRequested());
      await pumpEventQueue();

      expect((bloc.state as DebtorMonetaryRecordHistoryLoaded).expandedMonths, {
        october,
      });
    });

    test('If the person can\'t be read, it still reloads the history with '
        'the person it has', () async {
      await openAnasPage();
      when(() => loadDebtors())
          .thenAnswer((_) async => const Left(DefaultFailure('boom')));
      clearInteractions(loadHistory);

      bloc.add(const DebtorRefreshRequested());
      await pumpEventQueue();

      verify(() => loadHistory(ana)).called(1);
      expect(
        bloc.state,
        DebtorMonetaryRecordHistoryLoaded(
          monetaryRecordHistory: [lunch],
          debtor: ana,
        ),
      );
    });

    test('Before the page opens, it does nothing', () async {
      bloc.add(const DebtorRefreshRequested());
      await pumpEventQueue();

      verifyNever(() => loadDebtors());
      expect(bloc.state, DebtorMonetaryRecordHistoryInitial());
    });
  });

  group('DebtorHistoryMonthToggled', () {
    test('Toggling a collapsed month expands it', () async {
      await openAnasPage();

      bloc.add(DebtorHistoryMonthToggled(month: october));
      await pumpEventQueue();

      expect(
        bloc.state,
        DebtorMonetaryRecordHistoryLoaded(
          monetaryRecordHistory: [lunch],
          debtor: ana,
          expandedMonths: {october},
        ),
      );
    });

    test('Toggling an expanded month collapses it again', () async {
      await openAnasPage();

      bloc
        ..add(DebtorHistoryMonthToggled(month: october))
        ..add(DebtorHistoryMonthToggled(month: october));
      await pumpEventQueue();

      expect(
        (bloc.state as DebtorMonetaryRecordHistoryLoaded).expandedMonths,
        isEmpty,
      );
    });

    test('Each month expands on its own', () async {
      await openAnasPage();

      bloc
        ..add(DebtorHistoryMonthToggled(month: october))
        ..add(DebtorHistoryMonthToggled(month: june));
      await pumpEventQueue();

      expect((bloc.state as DebtorMonetaryRecordHistoryLoaded).expandedMonths, {
        october,
        june,
      });
    });

    test(
      'After a failed undo, toggling still works on the loaded history',
      () async {
        when(
          () => removeRecord(
            monetaryRecord: any(named: 'monetaryRecord'),
            recordDebtor: any(named: 'recordDebtor'),
          ),
        ).thenAnswer((_) async => const Left(DefaultFailure('nope')));
        await openAnasPage();
        bloc.add(
          DebtorRecordChangeUndoRequested(
            change: RecordAdded(record: lunch, debtor: ana),
          ),
        );
        await pumpEventQueue();
        expect(bloc.state, const DebtorRecordUndoFailure());

        bloc.add(DebtorHistoryMonthToggled(month: october));
        await pumpEventQueue();

        expect(
          bloc.state,
          DebtorMonetaryRecordHistoryLoaded(
            monetaryRecordHistory: [lunch],
            debtor: ana,
            expandedMonths: {october},
          ),
        );
      },
    );

    test('Before the history loads, toggling does nothing', () async {
      bloc.add(DebtorHistoryMonthToggled(month: october));
      await pumpEventQueue();

      expect(bloc.state, DebtorMonetaryRecordHistoryInitial());
    });
  });

  group('DebtorRecordChangeUndoRequested', () {
    // Ana's balance as it was before the change, and as the change left it.
    final anaBefore = Debtor.create(
      id: 1,
      nickname: 'Ana',
      totalDebt: const Money(cents: 2500),
    ).asRight();
    final anaAfter = Debtor.create(
      id: 1,
      nickname: 'Ana',
      totalDebt: const Money(cents: 5700),
    ).asRight();

    // A recurrence's record with every field set, to see it come back
    // exactly.
    final streaming = OweRecord.create(
      id: 12,
      amount: RecordAmount.create(const Money(cents: 3200)).asRight(),
      description: 'Streaming',
      date: DateTime(2026, 10, 10, 8, 15),
      oweType: OweType.debt,
      recurrenceId: 3,
      recurrencePeriod: YearMonth(2026, 10),
    ).asRight();

    /// Undoes [change]. The page then reads the person from the database
    /// (`loadDebtors`) and loads their history again.
    Future<void> undo(RecordFlowResult change) async {
      bloc.add(DebtorRecordChangeUndoRequested(change: change));
      await pumpEventQueue();
    }

    test('Undoing a new record deletes it, and the page reads the balance '
        'from before back from the database', () async {
      when(
        () => removeRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).thenAnswer((_) async => Right(anaBefore));
      bloc.add(DebtorPageInitialized(debtor: anaAfter));
      await pumpEventQueue();
      when(() => loadHistory(any())).thenAnswer((_) async => const Right([]));
      when(() => loadDebtors()).thenAnswer((_) async => Right([anaBefore]));

      await undo(RecordAdded(record: streaming, debtor: anaAfter));

      verify(
        () => removeRecord(monetaryRecord: streaming, recordDebtor: anaAfter),
      ).called(1);
      verify(() => loadHistory(anaBefore)).called(1);
      expect(bloc.state, DebtorMonetaryRecordHistoryEmpty());
    });

    test('Undoing an edit saves the previous version back over the new '
        'one', () async {
      final edited = streaming
          .copyWith(
            amount: RecordAmount.create(const Money(cents: 5000)).asRight(),
          )
          .asRight();
      when(
        () => editRecord(
          newMonetaryRecord: any(named: 'newMonetaryRecord'),
          oldMonetaryRecord: any(named: 'oldMonetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).thenAnswer((_) async => Right(anaBefore));
      bloc.add(DebtorPageInitialized(debtor: anaAfter));
      await pumpEventQueue();
      when(() => loadDebtors()).thenAnswer((_) async => Right([anaBefore]));

      await undo(
        RecordEdited(record: edited, previous: streaming, debtor: anaAfter),
      );

      verify(
        () => editRecord(
          newMonetaryRecord: streaming,
          oldMonetaryRecord: edited,
          recordDebtor: anaAfter,
        ),
      ).called(1);
      expect(
        bloc.state,
        DebtorMonetaryRecordHistoryLoaded(
          monetaryRecordHistory: [lunch],
          debtor: anaBefore,
        ),
      );
    });

    test('Undoing a delete saves the same record again, id, date and '
        'recurrence link included, and the balance goes back', () async {
      when(
        () => addRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).thenAnswer(
        (invocation) async => Right((
          record: invocation.namedArguments[#monetaryRecord] as MonetaryRecord,
          debtor: anaAfter,
        )),
      );
      bloc.add(DebtorPageInitialized(debtor: anaBefore));
      await pumpEventQueue();
      when(() => loadHistory(any()))
          .thenAnswer((_) async => Right([streaming, lunch]));
      when(() => loadDebtors()).thenAnswer((_) async => Right([anaAfter]));

      await undo(RecordDeleted(record: streaming, debtor: anaBefore));

      final restored =
          verify(
                () => addRecord(
                  monetaryRecord: captureAny(named: 'monetaryRecord'),
                  recordDebtor: anaBefore,
                ),
              ).captured.single
              as OweRecord;
      expect(restored, streaming);
      expect(restored.id, 12);
      expect(restored.date, DateTime(2026, 10, 10, 8, 15));
      expect(restored.recurrenceId, 3);
      expect(restored.recurrencePeriod, YearMonth(2026, 10));
      expect(
        bloc.state,
        DebtorMonetaryRecordHistoryLoaded(
          monetaryRecordHistory: [streaming, lunch],
          debtor: anaAfter,
        ),
      );
    });

    test('A deleted payment comes back with its method', () async {
      final payment = PaymentRecord(
        id: 8,
        amount: RecordAmount.create(const Money(cents: 9500)).asRight(),
        date: DateTime(2026, 10, 5),
        paymentMethod: PaymentMethod.cash,
      );
      when(
        () => addRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).thenAnswer((_) async => Right((record: payment, debtor: anaAfter)));
      await openAnasPage();

      await undo(RecordDeleted(record: payment, debtor: ana));

      verify(() => addRecord(monetaryRecord: payment, recordDebtor: ana))
          .called(1);
    });

    test('The balance shown after an undo is the stored one, with recurring '
        'records created meanwhile', () async {
      // Undone in memory, Ana is back to R\$ 57,00; but R\$ 15,00 of a
      // recurrence was added in the background since the page loaded.
      final anaStored = anaAfter
          .copyWith(totalDebt: const Money(cents: 7200))
          .asRight();
      when(
        () => addRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).thenAnswer((_) async => Right((record: streaming, debtor: anaAfter)));
      bloc.add(DebtorPageInitialized(debtor: anaBefore));
      await pumpEventQueue();
      when(() => loadDebtors()).thenAnswer((_) async => Right([anaStored]));

      await undo(RecordDeleted(record: streaming, debtor: anaBefore));

      expect(
        (bloc.state as DebtorMonetaryRecordHistoryLoaded).debtor,
        anaStored,
      );
    });

    test('Undoing a record saved here for someone else deletes it, and the '
        'page stays on its own person', () async {
      final bia = Debtor.create(
        id: 2,
        nickname: 'Bia',
        totalDebt: const Money(cents: 3200),
      ).asRight();
      when(
        () => removeRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).thenAnswer(
        (_) async => Right(bia.copyWith(totalDebt: Money.zero).asRight()),
      );
      await openAnasPage();
      clearInteractions(loadHistory);

      await undo(RecordAdded(record: streaming, debtor: bia));

      verify(() => removeRecord(monetaryRecord: streaming, recordDebtor: bia))
          .called(1);
      verifyNever(() => loadDebtors());
      verifyNever(() => loadHistory(any()));
    });

    test(
      'When the undo fails, it says so and the page stays as it was',
      () async {
        when(
          () => removeRecord(
            monetaryRecord: any(named: 'monetaryRecord'),
            recordDebtor: any(named: 'recordDebtor'),
          ),
        ).thenAnswer((_) async => const Left(DefaultFailure('locked')));
        await openAnasPage();

        final states = expectLater(
          bloc.stream,
          emitsInOrder([
            const DebtorRecordUndoInProgress(),
            const DebtorRecordUndoFailure(),
          ]),
        );
        await undo(RecordAdded(record: streaming, debtor: ana));

        await states;
        verify(() => loadHistory(any())).called(1);
      },
    );
  });
}
