import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/app/bootstrap.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/edit_recurring_owe_record.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/end_recurring_owe_record.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/blocs/edit_recurring_record/edit_recurring_record_bloc.dart';
import 'package:owe_me/src/presentation/containers/recurring_records/edit_recurring_record_container.dart';
import 'package:owe_me/src/presentation/models/recurrence_edit_result.dart';
import 'package:owe_me/src/presentation/pages/recurring_records/edit_recurring_record_page.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_amount_field.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/end_recurrence_dialog.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/recurrence_end_selector.dart';

class MockEditRecurringOweRecord extends Mock
    implements EditRecurringOweRecord {}

class MockEndRecurringOweRecord extends Mock implements EndRecurringOweRecord {}

void main() {
  final getIt = GetIt.instance;
  late MockEditRecurringOweRecord editRecurrence;
  late MockEndRecurringOweRecord endRecurrence;

  // "Today": 13 December 2026.
  final today = DateTime(2026, 12, 13, 9);

  final ana = Debtor.create(
    id: 1,
    nickname: 'Ana Paula',
    totalDebt: const Money(cents: 9500),
  ).asRight();

  // `EditarRepeticao`: Streaming, R$ 15,00 every 10th with no end, created
  // October to December.
  final streaming = RecurringOweRecord.create(
    id: 1,
    debtorId: 1,
    oweType: OweType.debt,
    amount: RecordAmount.create(const Money(cents: 1500)).asRight(),
    description: 'Streaming',
    rule: RecurrenceRule.create(
      startDate: DateTime(2026, 10, 10),
      dayOfMonth: 10,
      occurrences: null,
    ).asRight(),
    lastGeneratedPeriod: YearMonth(2026, 12),
  ).asRight();

  String currency(int cents) =>
      MoneyFormatter.toStringCurrency(Money(cents: cents));

  setUpAll(() {
    initializeIntlLocale();
    registerFallbackValue(streaming);
    registerFallbackValue(RecordAmount.create(const Money(cents: 1)).asRight());
  });

  setUp(() {
    editRecurrence = MockEditRecurringOweRecord();
    endRecurrence = MockEndRecurringOweRecord();
    when(
      () => editRecurrence(
        recurrence: any(named: 'recurrence'),
        amount: any(named: 'amount'),
        description: any(named: 'description'),
        dayOfMonth: any(named: 'dayOfMonth'),
        occurrences: any(named: 'occurrences'),
      ),
    ).thenAnswer((_) async => Right(streaming));
    when(
      () => endRecurrence(
        recurrence: any(named: 'recurrence'),
        today: any(named: 'today'),
      ),
    ).thenAnswer((_) async => Right(streaming.end(today).asRight()));
    getIt.registerFactoryParam<
      EditRecurringRecordBloc,
      RecurringOweRecord,
      void
    >(
      (recurrence, _) => EditRecurringRecordBloc(
        recurrence: recurrence,
        editRecurringOweRecord: editRecurrence,
        endRecurringOweRecord: endRecurrence,
        now: () => today,
      ),
    );
  });

  tearDown(() => getIt.reset());

  /// What the page closed with, once it did.
  late RecurrenceEditResult? outcome;

  /// Opens the page on a screen of [physicalSize] pixels, [pixelRatio] pixels
  /// to the logical pixel.
  Future<void> openPage(
    WidgetTester tester, {
    Size physicalSize = const Size(390, 844),
    double pixelRatio = 1,
  }) async {
    outcome = null;
    tester.view
      ..physicalSize = physicalSize
      ..devicePixelRatio = pixelRatio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                outcome = await EditRecurringRecordContainer.open(
                  context,
                  recurrence: streaming,
                  debtor: ana,
                );
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  Finder amountText() => find.descendant(
    of: find.byType(RecordAmountField),
    matching: find.byType(TextField),
  );

  Finder fieldWithLabel(String label) => find.byWidgetPredicate(
    (widget) => widget is Semantics && widget.properties.label == label,
  );

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
  }

  testWidgets('the header names the person and the type', (tester) async {
    await openPage(tester);

    expect(find.text('Editar repetição'), findsOneWidget);
    expect(find.text('Ana Paula · Me deve'), findsOneWidget);
  });

  testWidgets('the fields start as the recurrence is, with "Sem fim" on and '
      'no "Antes"', (tester) async {
    await openPage(tester);

    expect(find.text('Valor'), findsOneWidget);
    expect(find.textContaining('Antes'), findsNothing);
    expect(find.text('Descrição'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Streaming'), findsOneWidget);
    expect(find.text('Dia do mês'), findsOneWidget);
    expect(find.text('Todo dia '), findsOneWidget);
    expect(find.widgetWithText(TextField, '10'), findsOneWidget);
    expect(find.text('Até quando'), findsOneWidget);
    final selector = tester.widget<RecurrenceEndSelector>(
      find.byType(RecurrenceEndSelector),
    );
    expect(selector.hasEnd, isFalse);
    // No months with "Sem fim".
    expect(find.byTooltip('Menos um mês'), findsNothing);
  });

  testWidgets('"Antes" shows the saved amount only while the amount differs '
      '(EditarRepeticao)', (tester) async {
    await openPage(tester);

    await tester.enterText(amountText(), '1800');
    await tester.pump();
    expect(find.text('Antes: ${currency(1500)}'), findsOneWidget);

    await tester.enterText(amountText(), '1500');
    await tester.pump();
    expect(find.textContaining('Antes'), findsNothing);
  });

  testWidgets("each field's key reads what it does: next, next, then done "
      '(#43)', (tester) async {
    await openPage(tester);
    final description = find.widgetWithText(TextField, 'Streaming');
    final day = find.widgetWithText(TextField, '10');
    TextField field(Finder finder) => tester.widget<TextField>(finder);

    expect(field(amountText()).textInputAction, TextInputAction.next);
    expect(field(description).textInputAction, TextInputAction.next);
    expect(field(day).textInputAction, TextInputAction.done);

    await tester.tap(amountText());
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(field(description).focusNode!.hasFocus, isTrue);

    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(field(day).focusNode!.hasFocus, isTrue);

    // The day is the last field: its ✓ closes the keyboard, and saves
    // nothing, since "Até quando" is still below it.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(field(day).focusNode!.hasFocus, isFalse);
    verifyNever(
      () => editRecurrence(
        recurrence: any(named: 'recurrence'),
        amount: any(named: 'amount'),
        description: any(named: 'description'),
        dayOfMonth: any(named: 'dayOfMonth'),
        occurrences: any(named: 'occurrences'),
      ),
    );
  });

  testWidgets('the note says the changes start at the next one and the 3 '
      'created keep their amount', (tester) async {
    await openPage(tester);

    expect(
      find.text(
        'Vale a partir da próxima, em 10 de janeiro. As 3 já anotadas '
        '(outubro a dezembro) continuam com ${currency(1500)}.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a new day moves the date in the note', (tester) async {
    await openPage(tester);

    await tester.enterText(find.widgetWithText(TextField, '10'), '5');
    await tester.pump();

    expect(find.textContaining('em 5 de janeiro.'), findsOneWidget);
  });

  testWidgets('"Por meses" shows − / + and the last date', (tester) async {
    await openPage(tester);

    await tester.tap(find.text('Por meses'));
    await tester.pumpAndSettle();

    expect(find.text('12 meses'), findsOneWidget);
    expect(find.text('Última: 10 de setembro de 2027'), findsOneWidget);
  });

  testWidgets('"Salvar" saves the new terms and closes the page', (
    tester,
  ) async {
    await openPage(tester);

    await tester.enterText(amountText(), '1800');
    await tester.enterText(
      find.widgetWithText(TextField, 'Streaming'),
      'Netflix',
    );
    await save(tester);

    final amount =
        verify(
              () => editRecurrence(
                recurrence: streaming,
                amount: captureAny(named: 'amount'),
                description: 'Netflix',
                dayOfMonth: 10,
                occurrences: null,
              ),
            ).captured.single
            as RecordAmount;
    expect(amount.value, const Money(cents: 1800));
    expect(find.byType(EditRecurringRecordPage), findsNothing);
    expect(outcome, isA<RecurrenceSaved>());
  });

  testWidgets('a day out of range is refused with its message', (tester) async {
    await openPage(tester);

    await tester.enterText(find.widgetWithText(TextField, '10'), '0');
    await save(tester);

    expect(find.text('Escolha um dia entre 1 e 31.'), findsOneWidget);
    expect(find.byType(EditRecurringRecordPage), findsOneWidget);
    expect(fieldWithLabel('Dia do mês'), findsOneWidget);
  });

  testWidgets('a failed save says so and stays', (tester) async {
    when(
      () => editRecurrence(
        recurrence: any(named: 'recurrence'),
        amount: any(named: 'amount'),
        description: any(named: 'description'),
        dayOfMonth: any(named: 'dayOfMonth'),
        occurrences: any(named: 'occurrences'),
      ),
    ).thenAnswer((_) async => const Left(DefaultFailure('db')));
    await openPage(tester);

    await save(tester);

    expect(find.text('Não foi possível salvar a repetição.'), findsOneWidget);
    expect(find.byType(EditRecurringRecordPage), findsOneWidget);
  });

  group('"Encerrar"', () {
    testWidgets('asks first, saying the records created stay', (tester) async {
      await openPage(tester);

      await tester.tap(find.text('Encerrar'));
      await tester.pumpAndSettle();

      expect(find.byType(EndRecurrenceDialog), findsOneWidget);
      expect(find.text('Encerrar a repetição?'), findsOneWidget);
      expect(
        find.text('Ela para de criar anotações. As 3 já anotadas ficam.'),
        findsOneWidget,
      );
    });

    testWidgets('"Cancelar" keeps it going', (tester) async {
      await openPage(tester);
      await tester.tap(find.text('Encerrar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      verifyNever(
        () => endRecurrence(
          recurrence: any(named: 'recurrence'),
          today: any(named: 'today'),
        ),
      );
      expect(find.byType(EditRecurringRecordPage), findsOneWidget);
    });

    testWidgets('confirming ends it today and closes the page', (tester) async {
      await openPage(tester);
      await tester.tap(find.text('Encerrar'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Encerrar'));
      await tester.pumpAndSettle();

      verify(() => endRecurrence(recurrence: streaming, today: today))
          .called(1);
      expect(find.byType(EditRecurringRecordPage), findsNothing);
      expect(outcome, isA<RecurrenceEnded>());
      expect(outcome!.recurrence.hasEnded, isTrue);
    });
  });

  group('"Até quando" on a 1080 px phone, in Inter', () {
    // 1080 × 2400 at 420 dpi: 411 logical pixels wide.
    const phone = Size(1080, 2400);
    const pixelRatio = 2.625;

    setUpAll(() async {
      final inter = FontLoader('Inter')
        ..addFont(rootBundle.load('assets/fonts/Inter[opsz,wght].ttf'));
      await inter.load();
    });

    /// Whether [label] is drawn at the size it was laid out at: the pill
    /// didn't have to shrink it to keep it on one line.
    void expectFullSize(WidgetTester tester, String label) {
      final laidOut = tester.getSize(find.text(label));
      final drawn = tester.getRect(find.text(label)).size;
      expect(drawn.width, moreOrLessEquals(laidOut.width, epsilon: 0.01));
      expect(laidOut.height, lessThan(30), reason: '$label is on one line');
    }

    double topOf(WidgetTester tester, String text) =>
        tester.getTopLeft(find.text(text)).dy;

    testWidgets('at 1.0×, sits beside the day with both labels on one line, '
        'whichever is on', (tester) async {
      await openPage(tester, physicalSize: phone, pixelRatio: pixelRatio);

      expect(topOf(tester, 'Até quando'), topOf(tester, 'Dia do mês'));
      expectFullSize(tester, 'Sem fim');
      expectFullSize(tester, 'Por meses');

      // With its ✓, "Por meses" is the widest a segment gets.
      await tester.tap(find.text('Por meses'));
      await tester.pumpAndSettle();
      expect(topOf(tester, 'Até quando'), topOf(tester, 'Dia do mês'));
      expectFullSize(tester, 'Sem fim');
      expectFullSize(tester, 'Por meses');
    });

    testWidgets('at 1.3×, goes under the day, its labels on one line at full '
        'size', (tester) async {
      final binding = TestWidgetsFlutterBinding.instance;
      binding.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(binding.platformDispatcher.clearTextScaleFactorTestValue);

      await openPage(tester, physicalSize: phone, pixelRatio: pixelRatio);
      await tester.tap(find.text('Por meses'));
      await tester.pumpAndSettle();

      expect(
        topOf(tester, 'Até quando'),
        greaterThan(tester.getBottomLeft(find.text('Todo dia ')).dy),
      );
      expectFullSize(tester, 'Sem fim');
      expectFullSize(tester, 'Por meses');
      expect(tester.takeException(), isNull);
    });
  });
}
