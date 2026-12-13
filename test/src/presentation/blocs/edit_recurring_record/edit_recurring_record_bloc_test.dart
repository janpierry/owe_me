import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/edit_recurring_owe_record.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/end_recurring_owe_record.dart';
import 'package:owe_me/src/domain/validation/failures/amount_validation_failures.dart';
import 'package:owe_me/src/domain/validation/failures/recurrence_validation_failures.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/blocs/edit_recurring_record/edit_recurring_record_bloc.dart';

class MockEditRecurringOweRecord extends Mock
    implements EditRecurringOweRecord {}

class MockEndRecurringOweRecord extends Mock implements EndRecurringOweRecord {}

void main() {
  late MockEditRecurringOweRecord editRecurrence;
  late MockEndRecurringOweRecord endRecurrence;
  late EditRecurringRecordBloc bloc;
  late List<EditRecurringRecordState> states;
  late StreamSubscription<EditRecurringRecordState> statesSubscription;

  // "Today": 13 December 2026.
  final today = DateTime(2026, 12, 13, 9);

  RecurringOweRecord recurrence({int? occurrences}) =>
      RecurringOweRecord.create(
        id: 1,
        debtorId: 1,
        oweType: OweType.debt,
        amount: RecordAmount.create(const Money(cents: 1500)).asRight(),
        description: 'Streaming',
        rule: RecurrenceRule.create(
          startDate: DateTime(2026, 10, 10),
          dayOfMonth: 10,
          occurrences: occurrences,
        ).asRight(),
        lastGeneratedPeriod: YearMonth(2026, 12),
      ).asRight();

  // `EditarRepeticao`: Streaming, R$ 15,00 every 10th with no end, created
  // October to December.
  final streaming = recurrence();

  setUpAll(() {
    registerFallbackValue(streaming);
    registerFallbackValue(RecordAmount.create(const Money(cents: 1)).asRight());
  });

  void open(RecurringOweRecord recurrence) {
    bloc = EditRecurringRecordBloc(
      recurrence: recurrence,
      editRecurringOweRecord: editRecurrence,
      endRecurringOweRecord: endRecurrence,
      now: () => today,
    );
    states = [];
    statesSubscription = bloc.stream.listen(states.add);
  }

  setUp(() {
    editRecurrence = MockEditRecurringOweRecord();
    endRecurrence = MockEndRecurringOweRecord();
    open(streaming);
  });

  tearDown(() async {
    await statesSubscription.cancel();
    await bloc.close();
  });

  Future<void> send(EditRecurringRecordEvent event) async {
    bloc.add(event);
    await pumpEventQueue();
  }

  void stubEdit(Future<Either<Failure, RecurringOweRecord>> Function() answer) {
    when(
      () => editRecurrence(
        recurrence: any(named: 'recurrence'),
        amount: any(named: 'amount'),
        description: any(named: 'description'),
        dayOfMonth: any(named: 'dayOfMonth'),
        occurrences: any(named: 'occurrences'),
      ),
    ).thenAnswer((_) => answer());
  }

  void stubEnd(Future<Either<Failure, RecurringOweRecord>> Function() answer) {
    when(
      () => endRecurrence(
        recurrence: any(named: 'recurrence'),
        today: any(named: 'today'),
      ),
    ).thenAnswer((_) => answer());
  }

  void verifyNothingSaved() {
    verifyNever(
      () => editRecurrence(
        recurrence: any(named: 'recurrence'),
        amount: any(named: 'amount'),
        description: any(named: 'description'),
        dayOfMonth: any(named: 'dayOfMonth'),
        occurrences: any(named: 'occurrences'),
      ),
    );
  }

  group('opening', () {
    test('fills the form with the recurrence as it is', () {
      final state = bloc.state;
      expect(state.amount.value, const Money(cents: 1500));
      expect(state.description.value, 'Streaming');
      expect(state.day.value, 10);
      expect(state.hasEnd, isFalse);
      expect(state.occurrences, isNull);
      expect(state.status, EditRecurringRecordStatus.editing);
      expect(state.isValid, isTrue);
    });

    test('the changes start at the next record, in January; the 3 created '
        'keep their terms', () {
      expect(bloc.state.nextDate, DateTime(2027, 1, 10));
      expect(bloc.state.recordedCount, 3);
      expect(bloc.state.recordedMonths, (
        YearMonth(2026, 10),
        YearMonth(2026, 12),
      ));
    });

    test('"Por meses" starts at 12 for one with no end', () {
      expect(bloc.state.months, 12);
    });

    test('one with an end starts on "Por meses" with its count', () async {
      await statesSubscription.cancel();
      await bloc.close();
      open(recurrence(occurrences: 10));

      expect(bloc.state.hasEnd, isTrue);
      expect(bloc.state.months, 10);
      expect(bloc.state.lastDate, DateTime(2027, 7, 10));
    });
  });

  group('the fields', () {
    test('a zero amount is refused at once', () async {
      await send(const EditRecurringRecordAmountChanged(amount: Money.zero));

      expect(bloc.state.amount.failure, isA<AmountZeroOrLessFailure>());
      expect(bloc.state.amount.showError, isTrue);
      expect(bloc.state.isValid, isFalse);
    });

    test('a day out of 1 to 31, or none, is refused', () async {
      await send(const EditRecurringRecordDayChanged(text: '32'));
      expect(
        bloc.state.day.failure,
        isA<RecurrenceDayOfMonthOutOfRangeFailure>(),
      );

      await send(const EditRecurringRecordDayChanged(text: ''));
      expect(bloc.state.day.value, isNull);
      expect(bloc.state.isValid, isFalse);

      await send(const EditRecurringRecordDayChanged(text: '31'));
      expect(bloc.state.day.value, 31);
      expect(bloc.state.isValid, isTrue);
    });

    test('a new day moves the next record to it', () async {
      await send(const EditRecurringRecordDayChanged(text: '5'));

      expect(bloc.state.nextDate, DateTime(2027, 1, 5));
    });

    test('"Por meses" limits it; − never goes below 2', () async {
      await statesSubscription.cancel();
      await bloc.close();
      open(
        RecurringOweRecord.create(
          id: 1,
          debtorId: 1,
          oweType: OweType.debt,
          amount: RecordAmount.create(const Money(cents: 1500)).asRight(),
          description: 'Streaming',
          rule: RecurrenceRule.create(
            startDate: DateTime(2026, 12, 10),
            dayOfMonth: 10,
            occurrences: null,
          ).asRight(),
          lastGeneratedPeriod: YearMonth(2026, 12),
        ).asRight(),
      );

      await send(const EditRecurringRecordEndChanged(hasEnd: true));
      await send(const EditRecurringRecordMonthsChanged(months: 1));

      expect(bloc.state.occurrences, 2);
    });

    test(
      'nor below the records already created: as many ends it now',
      () async {
        await send(const EditRecurringRecordEndChanged(hasEnd: true));
        await send(const EditRecurringRecordMonthsChanged(months: 2));

        expect(bloc.state.months, 3);
        expect(bloc.state.endsNow, isTrue);
      },
    );

    test('"Sem fim" drops the limit again', () async {
      await send(const EditRecurringRecordEndChanged(hasEnd: true));
      await send(const EditRecurringRecordEndChanged(hasEnd: false));

      expect(bloc.state.occurrences, isNull);
    });
  });

  group('"Salvar": only the months not created yet change', () {
    test('saves the new terms through the edit use case', () async {
      final edited = recurrence(occurrences: 10);
      stubEdit(() async => Right(edited));

      await send(
        const EditRecurringRecordAmountChanged(amount: Money(cents: 1800)),
      );
      await send(
        const EditRecurringRecordDescriptionChanged(description: ' Netflix '),
      );
      await send(const EditRecurringRecordDayChanged(text: '12'));
      await send(const EditRecurringRecordEndChanged(hasEnd: true));
      await send(const EditRecurringRecordMonthsChanged(months: 10));
      await send(const EditRecurringRecordSaveRequested());

      final amount =
          verify(
                () => editRecurrence(
                  recurrence: streaming,
                  amount: captureAny(named: 'amount'),
                  description: 'Netflix',
                  dayOfMonth: 12,
                  occurrences: 10,
                ),
              ).captured.single
              as RecordAmount;
      expect(amount.value, const Money(cents: 1800));
      expect(bloc.state.status, EditRecurringRecordStatus.saved);
      expect(bloc.state.result, edited);
      verifyNever(
        () => endRecurrence(
          recurrence: any(named: 'recurrence'),
          today: any(named: 'today'),
        ),
      );
    });

    test('an empty description saves none', () async {
      stubEdit(() async => Right(streaming));

      await send(const EditRecurringRecordDescriptionChanged(description: ''));
      await send(const EditRecurringRecordSaveRequested());

      verify(
        () => editRecurrence(
          recurrence: streaming,
          amount: any(named: 'amount'),
          description: null,
          dayOfMonth: 10,
          occurrences: null,
        ),
      ).called(1);
    });

    test('an invalid field saves nothing and shows every message', () async {
      await send(const EditRecurringRecordDayChanged(text: '0'));
      await send(const EditRecurringRecordSaveRequested());

      verifyNothingSaved();
      expect(bloc.state.day.showError, isTrue);
      expect(bloc.state.amount.showError, isTrue);
      expect(bloc.state.status, EditRecurringRecordStatus.editing);
    });

    test('a failure is reported and the user can try again', () async {
      stubEdit(() async => const Left(DefaultFailure('db')));

      await send(const EditRecurringRecordSaveRequested());

      expect(bloc.state.status, EditRecurringRecordStatus.saveFailed);
      expect(bloc.state.isBusy, isFalse);
    });

    test('a double tap saves once', () async {
      final completer = Completer<Either<Failure, RecurringOweRecord>>();
      stubEdit(() => completer.future);

      bloc
        ..add(const EditRecurringRecordSaveRequested())
        ..add(const EditRecurringRecordSaveRequested());
      await pumpEventQueue();
      completer.complete(Right(streaming));
      await pumpEventQueue();

      verify(
        () => editRecurrence(
          recurrence: any(named: 'recurrence'),
          amount: any(named: 'amount'),
          description: any(named: 'description'),
          dayOfMonth: any(named: 'dayOfMonth'),
          occurrences: any(named: 'occurrences'),
        ),
      ).called(1);
    });
  });

  group('"Encerrar"', () {
    test('ends it today through the end use case', () async {
      final ended = streaming.end(today).asRight();
      stubEnd(() async => Right(ended));

      await send(const EditRecurringRecordEndRequested());

      verify(() => endRecurrence(recurrence: streaming, today: today))
          .called(1);
      expect(states.map((state) => state.status), [
        EditRecurringRecordStatus.ending,
        EditRecurringRecordStatus.ended,
      ]);
      expect(bloc.state.result, ended);
      verifyNothingSaved();
    });

    test('ends it even with a field left invalid', () async {
      stubEnd(() async => Right(streaming.end(today).asRight()));
      await send(const EditRecurringRecordDayChanged(text: ''));

      await send(const EditRecurringRecordEndRequested());

      expect(bloc.state.status, EditRecurringRecordStatus.ended);
    });

    test('a failure is reported', () async {
      stubEnd(() async => const Left(DefaultFailure('db')));

      await send(const EditRecurringRecordEndRequested());

      expect(bloc.state.status, EditRecurringRecordStatus.endFailed);
      expect(bloc.state.isBusy, isFalse);
    });
  });
}
