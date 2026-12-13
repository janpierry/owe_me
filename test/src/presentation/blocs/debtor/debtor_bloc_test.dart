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
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/blocs/debtor/debtor_bloc.dart';

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockLoadDebtorMonetaryRecordHistory extends Mock
    implements LoadDebtorMonetaryRecordHistory {}

class MockLoadDebtorRecurringOweRecords extends Mock
    implements LoadDebtorRecurringOweRecords {}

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
    removeRecord = MockRemoveMonetaryRecordAndUpdateDebtor();
    when(() => loadHistory(any())).thenAnswer((_) async => Right([lunch]));
    when(() => loadDebtors()).thenAnswer((_) async => Right([ana]));
    bloc = DebtorBloc(
      loadDebtors: loadDebtors,
      loadDebtorMonetaryRecordHistory: loadHistory,
      loadDebtorRecurringOweRecords: loadRecurrences,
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
      'After a failed removal, toggling still works on the loaded history',
      () async {
        when(
          () => removeRecord(
            monetaryRecord: any(named: 'monetaryRecord'),
            recordDebtor: any(named: 'recordDebtor'),
          ),
        ).thenAnswer((_) async => const Left(DefaultFailure('nope')));
        await openAnasPage();
        bloc.add(DebtorRemoveMonetaryRecordRequested(monetaryRecord: lunch));
        await pumpEventQueue();
        expect(
          bloc.state,
          const DebtorRemoveMonetaryRecordError(message: 'nope'),
        );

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

  group('DebtorRemoveMonetaryRecordRequested', () {
    test('It removes the record and hands back the updated person', () async {
      final updated = Debtor.create(
        id: 1,
        nickname: 'Ana',
        totalDebt: Money.zero,
      ).asRight();
      when(
        () => removeRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).thenAnswer((_) async => Right(updated));
      await openAnasPage();

      final states = expectLater(
        bloc.stream,
        emitsInOrder([
          DebtorRemoveMonetaryRecordInProgress(),
          DebtorRemoveMonetaryRecordSuccess(updatedDebtor: updated),
        ]),
      );
      bloc.add(DebtorRemoveMonetaryRecordRequested(monetaryRecord: lunch));

      await states;
      verify(() => removeRecord(monetaryRecord: lunch, recordDebtor: ana))
          .called(1);
    });
  });
}
