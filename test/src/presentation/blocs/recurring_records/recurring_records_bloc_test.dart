import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/blocs/recurring_records/recurring_records_bloc.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';

class MockLoadDebtorRecurringOweRecords extends Mock
    implements LoadDebtorRecurringOweRecords {}

void main() {
  late MockLoadDebtorRecurringOweRecords loadRecurrences;
  late RecurringRecordsBloc bloc;
  late List<RecurringRecordsState> states;
  late StreamSubscription<RecurringRecordsState> statesSubscription;

  final ana = Debtor.create(
    id: 1,
    nickname: 'Ana Paula',
    totalDebt: const Money(cents: 9500),
  ).asRight();

  RecurringOweRecord recurrence({
    required int id,
    required String description,
    int? occurrences,
    YearMonth? lastGeneratedPeriod,
    DateTime? endedAt,
  }) => RecurringOweRecord.create(
    id: id,
    debtorId: 1,
    oweType: OweType.debt,
    amount: RecordAmount.create(const Money(cents: 1500)).asRight(),
    description: description,
    rule: RecurrenceRule.create(
      startDate: DateTime(2026, 10, 10),
      dayOfMonth: 10,
      occurrences: occurrences,
    ).asRight(),
    lastGeneratedPeriod: lastGeneratedPeriod,
    endedAt: endedAt,
  ).asRight();

  // `PessoaRepeticoes`: Streaming goes on; the show tickets were 2 of 2; the
  // gym was ended by hand.
  final streaming = recurrence(
    id: 1,
    description: 'Streaming',
    lastGeneratedPeriod: YearMonth(2026, 12),
  );
  final tickets = recurrence(
    id: 2,
    description: 'Ingresso do show',
    occurrences: 2,
    lastGeneratedPeriod: YearMonth(2026, 11),
  );
  final gym = recurrence(
    id: 3,
    description: 'Academia',
    lastGeneratedPeriod: YearMonth(2026, 11),
    endedAt: DateTime(2026, 11, 20),
  );

  setUp(() {
    loadRecurrences = MockLoadDebtorRecurringOweRecords();
    bloc = RecurringRecordsBloc(
      debtor: ana,
      loadDebtorRecurringOweRecords: loadRecurrences,
    );
    states = [];
    statesSubscription = bloc.stream.listen(states.add);
  });

  tearDown(() async {
    await statesSubscription.cancel();
    await bloc.close();
  });

  void stubLoad(Either<Failure, List<RecurringOweRecord>> answer) {
    when(() => loadRecurrences(ana)).thenAnswer((_) async => answer);
  }

  Future<void> load() async {
    bloc.add(const RecurringRecordsLoadRequested());
    await pumpEventQueue();
  }

  test('starts with the person and nothing loaded', () {
    expect(bloc.state.debtor, ana);
    expect(bloc.state.status, FormStatus.initial);
    expect(bloc.state.recurrences, isEmpty);
  });

  test('loads the person\'s recurrences', () async {
    stubLoad(Right([streaming, tickets]));

    await load();

    expect(states.map((state) => state.status), [
      FormStatus.loading,
      FormStatus.success,
    ]);
    expect(bloc.state.recurrences, [streaming, tickets]);
    verify(() => loadRecurrences(ana)).called(1);
  });

  test('groups them in "Ativa" and "Encerrada": reaching the limit or being '
      'ended both end one', () async {
    stubLoad(Right([streaming, tickets, gym]));

    await load();

    expect(bloc.state.active, [streaming]);
    expect(bloc.state.ended, [tickets, gym]);
  });

  test('a failure shows as an error', () async {
    stubLoad(const Left(DefaultFailure('db')));

    await load();

    expect(bloc.state.status, FormStatus.error);
  });

  test('a reload keeps the list on screen until the new one arrives', () async {
    stubLoad(Right([streaming]));
    await load();
    final ended = streaming.end(DateTime(2026, 12, 13)).asRight();
    stubLoad(Right([ended]));
    states.clear();

    await load();

    expect(states.map((state) => state.status), [FormStatus.success]);
    expect(bloc.state.active, isEmpty);
    expect(bloc.state.ended, [ended]);
  });
}
