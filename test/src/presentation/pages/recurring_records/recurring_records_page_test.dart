import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/app/bootstrap.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/edit_recurring_owe_record.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/end_recurring_owe_record.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/blocs/edit_recurring_record/edit_recurring_record_bloc.dart';
import 'package:owe_me/src/presentation/blocs/recurring_records/recurring_records_bloc.dart';
import 'package:owe_me/src/presentation/containers/recurring_records/recurring_records_container.dart';
import 'package:owe_me/src/presentation/notifiers/generated_records_notifier.dart';
import 'package:owe_me/src/presentation/pages/recurring_records/edit_recurring_record_page.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/recurrence_list_row.dart';

class MockLoadDebtorRecurringOweRecords extends Mock
    implements LoadDebtorRecurringOweRecords {}

class MockEditRecurringOweRecord extends Mock
    implements EditRecurringOweRecord {}

class MockEndRecurringOweRecord extends Mock implements EndRecurringOweRecord {}

void main() {
  final getIt = GetIt.instance;
  late MockLoadDebtorRecurringOweRecords loadRecurrences;
  late MockEditRecurringOweRecord editRecurrence;
  late MockEndRecurringOweRecord endRecurrence;
  late GeneratedRecordsNotifier generatedRecords;
  late List<RecurringOweRecord> storedRecurrences;

  // "Today": 13 December 2026.
  final today = DateTime(2026, 12, 13, 9);

  final ana = Debtor.create(
    id: 1,
    nickname: 'Ana Paula',
    totalDebt: const Money(cents: 9500),
  ).asRight();

  RecurringOweRecord recurrence({
    required int id,
    required String description,
    required int cents,
    required DateTime startDate,
    int? occurrences,
    YearMonth? lastGeneratedPeriod,
    DateTime? endedAt,
  }) => RecurringOweRecord.create(
    id: id,
    debtorId: 1,
    oweType: OweType.debt,
    amount: RecordAmount.create(Money(cents: cents)).asRight(),
    description: description,
    rule: RecurrenceRule.create(
      startDate: startDate,
      dayOfMonth: startDate.day,
      occurrences: occurrences,
    ).asRight(),
    lastGeneratedPeriod: lastGeneratedPeriod,
    endedAt: endedAt,
  ).asRight();

  // `PessoaRepeticoes`.
  final streaming = recurrence(
    id: 1,
    description: 'Streaming',
    cents: 1500,
    startDate: DateTime(2026, 10, 10),
    lastGeneratedPeriod: YearMonth(2026, 12),
  );
  final tickets = recurrence(
    id: 2,
    description: 'Ingresso do show',
    cents: 9000,
    startDate: DateTime(2026, 10, 15),
    occurrences: 2,
    lastGeneratedPeriod: YearMonth(2026, 11),
  );

  setUpAll(() {
    initializeIntlLocale();
    registerFallbackValue(ana);
    registerFallbackValue(streaming);
    registerFallbackValue(RecordAmount.create(const Money(cents: 1)).asRight());
  });

  setUp(() {
    storedRecurrences = [streaming, tickets];
    loadRecurrences = MockLoadDebtorRecurringOweRecords();
    when(() => loadRecurrences(any()))
        .thenAnswer((_) async => Right(storedRecurrences));
    editRecurrence = MockEditRecurringOweRecord();
    endRecurrence = MockEndRecurringOweRecord();
    generatedRecords = GeneratedRecordsNotifier();

    getIt
      ..registerSingleton<GeneratedRecordsNotifier>(generatedRecords)
      ..registerFactoryParam<RecurringRecordsBloc, Debtor, void>(
        (debtor, _) => RecurringRecordsBloc(
          debtor: debtor,
          loadDebtorRecurringOweRecords: loadRecurrences,
          now: () => today,
        ),
      )
      ..registerFactoryParam<EditRecurringRecordBloc, RecurringOweRecord, void>(
        (recurrence, _) => EditRecurringRecordBloc(
          recurrence: recurrence,
          editRecurringOweRecord: editRecurrence,
          endRecurringOweRecord: endRecurrence,
          now: () => today,
        ),
      );
  });

  tearDown(() async {
    generatedRecords.dispose();
    await getIt.reset();
  });

  Future<void> openPage(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  RecurringRecordsContainer.open(context, debtor: ana),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  Finder row(String description) => find.ancestor(
    of: find.text(description),
    matching: find.byType(RecurrenceListRow),
  );

  testWidgets('the header reads "Repetições" over the person\'s name', (
    tester,
  ) async {
    await openPage(tester);

    expect(find.text('Repetições'), findsOneWidget);
    expect(find.text('Ana Paula'), findsOneWidget);
    expect(find.byTooltip('Voltar'), findsOneWidget);
  });

  testWidgets('"Ativa · 1" and "Encerrada · 1", each with its rule and when '
      'it comes next or ended', (tester) async {
    await openPage(tester);

    expect(find.text('Ativa · 1'), findsOneWidget);
    expect(find.text('Encerrada · 1'), findsOneWidget);
    expect(
      find.descendant(
        of: row('Streaming'),
        matching: find.text('Todo dia 10 · sem data para acabar'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row('Streaming'),
        matching: find.text('Próxima: 10 de janeiro · 3 anotadas'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row('Ingresso do show'),
        matching: find.text('Todo dia 15 · 2 de 2'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row('Ingresso do show'),
        matching: find.text('Terminou em 15 de novembro'),
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Para criar uma repetição, anote normalmente e, no Confira, toque '
        'em Repetir.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('with only active ones, there is no "Encerrada"', (tester) async {
    storedRecurrences = [streaming];

    await openPage(tester);

    expect(find.text('Ativa · 1'), findsOneWidget);
    expect(find.textContaining('Encerrada'), findsNothing);
  });

  testWidgets('an ended one has no chevron and opens nothing', (tester) async {
    await openPage(tester);

    expect(
      find.descendant(
        of: row('Streaming'),
        matching: find.byIcon(Icons.chevron_right),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row('Ingresso do show'),
        matching: find.byIcon(Icons.chevron_right),
      ),
      findsNothing,
    );

    await tester.tap(find.text('Ingresso do show'));
    await tester.pumpAndSettle();

    expect(find.byType(EditRecurringRecordPage), findsNothing);
  });

  testWidgets('an active one opens "Editar repetição"; saving there reloads '
      'the list and says so', (tester) async {
    final edited = streaming
        .edit(
          amount: RecordAmount.create(const Money(cents: 1800)).asRight(),
          description: 'Streaming',
          dayOfMonth: 10,
          occurrences: null,
        )
        .asRight();
    when(
      () => editRecurrence(
        recurrence: any(named: 'recurrence'),
        amount: any(named: 'amount'),
        description: any(named: 'description'),
        dayOfMonth: any(named: 'dayOfMonth'),
        occurrences: any(named: 'occurrences'),
      ),
    ).thenAnswer((_) async {
      storedRecurrences = [edited, tickets];
      return Right(edited);
    });
    await openPage(tester);

    await tester.tap(find.text('Streaming'));
    await tester.pumpAndSettle();
    expect(find.byType(EditRecurringRecordPage), findsOneWidget);

    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.byType(EditRecurringRecordPage), findsNothing);
    expect(find.text('Repetição salva'), findsOneWidget);
    verify(() => loadRecurrences(ana)).called(2);
  });

  testWidgets('ending one there moves it to "Encerrada"', (tester) async {
    when(
      () => endRecurrence(
        recurrence: any(named: 'recurrence'),
        today: any(named: 'today'),
      ),
    ).thenAnswer((_) async {
      final ended = streaming.end(today).asRight();
      storedRecurrences = [ended, tickets];
      return Right(ended);
    });
    await openPage(tester);
    await tester.tap(find.text('Streaming'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Encerrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Encerrar'));
    await tester.pumpAndSettle();

    expect(find.text('Repetição encerrada'), findsOneWidget);
    expect(find.textContaining('Ativa'), findsNothing);
    expect(find.text('Encerrada · 2'), findsOneWidget);
    expect(
      find.descendant(
        of: row('Streaming'),
        matching: find.text('Terminou em 13 de dezembro'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('records created in the background reload the list', (
    tester,
  ) async {
    await openPage(tester);
    final advanced = recurrence(
      id: 1,
      description: 'Streaming',
      cents: 1500,
      startDate: DateTime(2026, 10, 10),
      lastGeneratedPeriod: YearMonth(2027, 1),
    );
    storedRecurrences = [advanced, tickets];

    generatedRecords.notify(1);
    await tester.pumpAndSettle();

    expect(find.text('Próxima: 10 de fevereiro · 4 anotadas'), findsOneWidget);
  });

  testWidgets('a failure to load says so', (tester) async {
    when(() => loadRecurrences(any()))
        .thenAnswer((_) async => const Left(DefaultFailure('db')));

    await openPage(tester);

    expect(find.text('Não deu para abrir as repetições.'), findsOneWidget);
  });
}
