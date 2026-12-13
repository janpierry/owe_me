import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/app/bootstrap.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/add_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_credits.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_debts.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/remove_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/add_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/edit_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_last_payment_method.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/add_recurring_owe_record.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/description_step/record_description_step_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/review_step/record_review_step_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/value_step/record_value_step_bloc.dart';
import 'package:owe_me/src/presentation/models/drafts/record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/record_date_option.dart';
import 'package:owe_me/src/presentation/models/enums/record_step.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_description_step_setup.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_flow_result.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_review_step_setup.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_description_step_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_review_step_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_value_step_page.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_review_repeat_row.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/repeat_record_sheet.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/description_step/record_description_field.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_flow_footer.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_stepper.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_balance_preview_panel.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_date_chips.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_payment_method_buttons.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_review_description_row.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_review_value_row.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_amount_field.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/edit_recurring_owe_record.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/end_recurring_owe_record.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/blocs/edit_recurring_record/edit_recurring_record_bloc.dart';
import 'package:owe_me/src/presentation/pages/recurring_records/edit_recurring_record_page.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_summary_card.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/source_recurrence_note.dart';
import 'package:owe_me/src/presentation/widgets/shared/undo_snack_bar.dart';

class MockEditRecurringOweRecord extends Mock
    implements EditRecurringOweRecord {}

class MockEndRecurringOweRecord extends Mock implements EndRecurringOweRecord {}

class MockAddRecurringOweRecord extends Mock implements AddRecurringOweRecord {}

class MockAddMonetaryRecordAndUpdateDebtor extends Mock
    implements AddMonetaryRecordAndUpdateDebtor {}

class MockEditMonetaryRecordAndUpdateDebtor extends Mock
    implements EditMonetaryRecordAndUpdateDebtor {}

class MockLoadDebtorFavoriteDebts extends Mock
    implements LoadDebtorFavoriteDebts {}

class MockLoadDebtorFavoriteCredits extends Mock
    implements LoadDebtorFavoriteCredits {}

class MockAddFavoriteDescription extends Mock
    implements AddFavoriteDescription {}

class MockRemoveFavoriteDescription extends Mock
    implements RemoveFavoriteDescription {}

class MockLoadLastPaymentMethod extends Mock implements LoadLastPaymentMethod {}

class MockRemoveMonetaryRecordAndUpdateDebtor extends Mock
    implements RemoveMonetaryRecordAndUpdateDebtor {}

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockAddDebtor extends Mock implements AddDebtor {}

class FakeFavoriteDescription extends Fake implements FavoriteDescription {}

class FakeAddFavoriteDescriptionParams extends Fake
    implements AddFavoriteDescriptionParams {}

void main() {
  late MockAddRecurringOweRecord addRecurrence;
  final getIt = GetIt.instance;
  const screen = Size(390, 844);
  // "Hoje" in these tests: Sunday, 13 December 2026.
  final now = DateTime(2026, 12, 13, 14, 30);

  final ana = Debtor.create(
    id: 1,
    nickname: 'Ana Paula',
    totalDebt: const Money(cents: 9500),
  ).asRight();
  final updatedAna = ana
      .copyWith(totalDebt: const Money(cents: 12700))
      .asRight();
  final almoco = FavoriteDescription.create(
    id: 1,
    description: 'Almoço',
    favoriteType: OweType.debt,
  ).asRight();

  // A saved debt the person page opens to edit (`EditarRegistro`).
  final cinema = OweRecord.create(
    id: 7,
    amount: RecordAmount.create(const Money(cents: 4500)).asRight(),
    description: 'Cinema',
    date: DateTime(2026, 12, 2, 20),
    oweType: OweType.debt,
  ).asRight();

  late MockAddMonetaryRecordAndUpdateDebtor addRecord;
  late MockEditMonetaryRecordAndUpdateDebtor editRecord;
  late MockRemoveMonetaryRecordAndUpdateDebtor removeRecord;
  late MockLoadDebtorFavoriteDebts loadFavoriteDebts;
  late MockLoadDebtorFavoriteCredits loadFavoriteCredits;
  late MockAddFavoriteDescription addFavorite;
  late MockRemoveFavoriteDescription removeFavorite;
  late MockLoadLastPaymentMethod loadLastPaymentMethod;
  late List<RecordFlowResult> saved;

  setUpAll(() async {
    // The chip of a picked day is written in pt-BR, as the app does.
    await initializeIntlLocale();
    registerFallbackValue(ana);
    registerFallbackValue(cinema);
    registerFallbackValue(FakeFavoriteDescription());
    registerFallbackValue(FakeAddFavoriteDescriptionParams());
  });

  setUp(() {
    addRecurrence = MockAddRecurringOweRecord();
    addRecord = MockAddMonetaryRecordAndUpdateDebtor();
    editRecord = MockEditMonetaryRecordAndUpdateDebtor();
    removeRecord = MockRemoveMonetaryRecordAndUpdateDebtor();
    loadFavoriteDebts = MockLoadDebtorFavoriteDebts();
    loadFavoriteCredits = MockLoadDebtorFavoriteCredits();
    addFavorite = MockAddFavoriteDescription();
    removeFavorite = MockRemoveFavoriteDescription();
    loadLastPaymentMethod = MockLoadLastPaymentMethod();
    when(() => loadLastPaymentMethod())
        .thenAnswer((_) async => const Right(PaymentMethod.pix));
    saved = [];
    when(() => loadFavoriteDebts(any()))
        .thenAnswer((_) async => Right([almoco]));
    when(() => loadFavoriteCredits(any()))
        .thenAnswer((_) async => const Right([]));
    when(() => removeFavorite(any()))
        .thenAnswer((_) async => const Right(null));
    when(
      () => addRecord(
        monetaryRecord: any(named: 'monetaryRecord'),
        recordDebtor: any(named: 'recordDebtor'),
      ),
    ).thenAnswer(
      (invocation) async => Right((
        record: (invocation.namedArguments[#monetaryRecord] as MonetaryRecord)
            .withId(41),
        debtor: updatedAna,
      )),
    );

    // The first two steps, which the card's rows open.
    final loadDebtors = MockLoadDebtors();
    when(() => loadDebtors()).thenAnswer((_) async => Right([ana]));
    getIt
      ..registerFactoryParam<RecordValueStepBloc, RecordValueStepSetup, void>(
        (setup, _) => RecordValueStepBloc(
          setup: setup,
          loadDebtors: loadDebtors,
          addDebtor: MockAddDebtor(),
        ),
      )
      ..registerFactoryParam<
        RecordDescriptionStepBloc,
        RecordDescriptionStepSetup,
        void
      >(
        (setup, _) => RecordDescriptionStepBloc(
          setup: setup,
          loadDebtorFavoriteDebts: loadFavoriteDebts,
          loadDebtorFavoriteCredits: loadFavoriteCredits,
          addFavoriteDescription: addFavorite,
          removeFavoriteDescription: removeFavorite,
        ),
      );
  });

  tearDown(() => getIt.reset());

  OweRecordDraft draft({
    int cents = 3200,
    String? description = 'Almoço',
    OweType oweType = OweType.debt,
  }) => OweRecordDraft(
    amount: Money(cents: cents),
    description: description,
    oweType: oweType,
  );

  Future<void> pumpStep(
    WidgetTester tester, {
    Debtor? debtor,
    RecordDraft? recordDraft,
    MonetaryRecord? recordToEdit,
    RecurringOweRecord? sourceRecurrence,
  }) async {
    tester.view
      ..physicalSize = screen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final setup = RecordReviewStepSetup(
      debtor: debtor ?? ana,
      draft: recordDraft ?? draft(),
      recordToEdit: recordToEdit,
      sourceRecurrence: sourceRecurrence,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        // The app's own locale, for the date picker.
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('pt', 'BR')],
        locale: const Locale('pt', 'BR'),
        home: BlocProvider(
          create: (_) => RecordReviewStepBloc(
            setup: setup,
            addMonetaryRecordAndUpdateDebtor: addRecord,
            editMonetaryRecordAndUpdateDebtor: editRecord,
            removeMonetaryRecordAndUpdateDebtor: removeRecord,
            loadDebtorFavoriteDebts: loadFavoriteDebts,
            loadDebtorFavoriteCredits: loadFavoriteCredits,
            addFavoriteDescription: addFavorite,
            removeFavoriteDescription: removeFavorite,
            loadLastPaymentMethod: loadLastPaymentMethod,
            addRecurringOweRecord: addRecurrence,
            now: () => now,
          )..add(const RecordReviewStepOpened()),
          child: RecordReviewStepPage(
            onDone: (context, result) => saved.add(result),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String currency(int cents) =>
      MoneyFormatter.toStringCurrency(Money(cents: cents));

  /// The text of a [MoneyText], whose "R$" is a span of its own.
  Finder amount(int cents) => find.text(currency(cents), findRichText: true);

  RecordDateOption selectedDate(WidgetTester tester) =>
      tester.widget<RecordDateChips>(find.byType(RecordDateChips)).selected;

  Finder footerButtonFinder() => find.descendant(
    of: find.byType(RecordFlowFooter),
    matching: find.byWidgetPredicate((widget) => widget is FilledButton),
  );

  FilledButton footerButton(WidgetTester tester) =>
      tester.widget<FilledButton>(footerButtonFinder());

  RecordFlowFooter footer(WidgetTester tester) =>
      tester.widget<RecordFlowFooter>(find.byType(RecordFlowFooter));

  /// "Excluir", in the footer when editing.
  Finder deleteButton() => find.descendant(
    of: find.byType(RecordFlowFooter),
    matching: find.byWidgetPredicate((widget) => widget is TextButton),
  );

  /// Opens the edit of [cinema], whose R\$ 45,00 Ana's R\$ 95,00 already
  /// counts, at [cents].
  Future<void> pumpEdit(WidgetTester tester, {int cents = 4500}) => pumpStep(
    tester,
    recordDraft: OweRecordDraft.fromEntity(cinema)
        .copyWith(amount: Money(cents: cents)),
    recordToEdit: cinema,
  );

  group('the header', () {
    testWidgets('a new record: "Nova anotação", a back arrow and step 3 of 3, '
        '"Confira"', (tester) async {
      await pumpStep(tester);

      expect(find.text('Nova anotação'), findsOneWidget);
      expect(find.byTooltip('Voltar'), findsOneWidget);
      final stepper = tester.widget<RecordStepper>(find.byType(RecordStepper));
      expect(stepper.current, RecordStep.review);
      expect(stepper.steps, hasLength(3));
      expect(find.text('Anotar'), findsOneWidget);
    });

    testWidgets('editing: "Editar anotação" over the nickname, no indicator, '
        'and "Excluir" beside "Salvar alterações" (EditarRegistro)', (
      tester,
    ) async {
      await pumpStep(
        tester,
        recordDraft: OweRecordDraft.fromEntity(cinema),
        recordToEdit: cinema,
      );

      expect(find.text('Editar anotação'), findsOneWidget);
      expect(find.byType(RecordStepper), findsNothing);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.text('Ana Paula'),
        ),
        findsOneWidget,
      );
      // "Salvar" where "Salvar alterações" doesn't fit; see the last group.
      expect(footer(tester).label, 'Salvar alterações');
      expect(footer(tester).shortLabel, 'Salvar');
      expect(find.text('Anotar'), findsNothing);
      expect(
        find.descendant(of: deleteButton(), matching: find.text('Excluir')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: deleteButton(),
          matching: find.byIcon(Icons.delete_outline),
        ),
        findsOneWidget,
      );
      final excluir = tester.widget<Text>(find.text('Excluir'));
      final color = DefaultTextStyle.of(tester.element(find.text('Excluir')))
          .style
          .color;
      expect(excluir.style?.color ?? color, OweMeTheme.light.colorScheme.error);
    });

    testWidgets('a new record has no "Excluir"', (tester) async {
      await pumpStep(tester);

      expect(find.text('Excluir'), findsNothing);
      expect(deleteButton(), findsNothing);
    });
  });

  group('the card', () {
    testWidgets('shows the person, type and amount, the description, and '
        '"Quando" on "Hoje" (AnotarResumo)', (tester) async {
      await pumpStep(tester);

      final valueRow = find.byType(RecordReviewValueRow);
      expect(
        find.descendant(of: valueRow, matching: find.text('Ana Paula')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: valueRow, matching: find.text('Me deve')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: valueRow, matching: amount(3200)),
        findsOneWidget,
      );
      final descriptionRow = find.byType(RecordReviewDescriptionRow);
      expect(
        find.descendant(of: descriptionRow, matching: find.text('Descrição')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: descriptionRow, matching: find.text('Almoço')),
        findsOneWidget,
      );
      expect(find.text('Quando'), findsOneWidget);
      expect(find.text('Hoje'), findsOneWidget);
      expect(find.text('Ontem'), findsOneWidget);
      expect(find.text('Outra data'), findsOneWidget);
      expect(selectedDate(tester), RecordDateOption.today);
      // Last, "Repetir", on "Não repete" (#68).
      expect(find.text('Repetir'), findsOneWidget);
      expect(find.text('Não repete'), findsOneWidget);
    });

    testWidgets('with no description, reads "Sem descrição" and has no star', (
      tester,
    ) async {
      await pumpStep(tester, recordDraft: draft(description: null));

      expect(find.text('Sem descrição'), findsOneWidget);
      expect(find.byTooltip('Salvar como favorita'), findsNothing);
      expect(find.byTooltip('Tirar das favoritas'), findsNothing);
    });

    testWidgets('the person row goes back to the first step, filled in, and '
        'brings the new amount back to this review', (tester) async {
      await pumpStep(tester);

      await tester.tap(find.byType(RecordReviewValueRow));
      await tester.pumpAndSettle();

      expect(find.byType(RecordValueStepPage), findsOneWidget);
      expect(find.text('Quem te deve?'), findsOneWidget);
      final amountField = find.descendant(
        of: find.byType(RecordAmountField),
        matching: find.byType(TextField),
      );
      expect(tester.widget<TextField>(amountField).controller!.text, '32,00');

      await tester.enterText(amountField, '5000');
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.byType(RecordValueStepPage), findsNothing);
      expect(
        find.descendant(
          of: find.byType(RecordReviewValueRow),
          matching: amount(5000),
        ),
        findsOneWidget,
      );
      expect(find.text('Almoço'), findsOneWidget);
      // R$ 95,00 + R$ 50,00.
      expect(amount(14500), findsOneWidget);
    });

    testWidgets('the description row goes back to the second step, filled '
        'in, and brings the new description back to this review', (
      tester,
    ) async {
      await pumpStep(tester);

      await tester.tap(find.text('Almoço'));
      await tester.pumpAndSettle();

      expect(find.byType(RecordDescriptionStepPage), findsOneWidget);
      final field = find.descendant(
        of: find.byType(RecordDescriptionField),
        matching: find.byType(TextField),
      );
      expect(tester.widget<TextField>(field).controller!.text, 'Almoço');

      await tester.enterText(field, 'Cinema');
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.byType(RecordDescriptionStepPage), findsNothing);
      expect(
        find.descendant(
          of: find.byType(RecordReviewDescriptionRow),
          matching: find.text('Cinema'),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'leaving a step without continuing keeps the review as it was',
      (tester) async {
        await pumpStep(tester);
        await tester.tap(find.text('Ontem'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Almoço'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Voltar'));
        await tester.pumpAndSettle();

        expect(find.text('Almoço'), findsOneWidget);
        expect(selectedDate(tester), RecordDateOption.yesterday);
      },
    );

    testWidgets('the star is filled for a favorite, and takes it out with '
        '"Desfazer"', (tester) async {
      when(() => addFavorite(any())).thenAnswer((_) async => Right(almoco));
      await pumpStep(tester);

      await tester.tap(find.byTooltip('Tirar das favoritas'));
      await tester.pumpAndSettle();

      verify(() => removeFavorite(almoco)).called(1);
      expect(find.text('“Almoço” saiu das favoritas'), findsOneWidget);
      expect(
        tester.widget<SnackBar>(find.byType(SnackBar)).duration,
        UndoSnackBar.duration,
      );
      expect(find.byTooltip('Salvar como favorita'), findsOneWidget);

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();

      verify(() => addFavorite(any())).called(1);
      expect(find.byTooltip('Tirar das favoritas'), findsOneWidget);
    });
  });

  group('"Quando"', () {
    testWidgets('"Ontem" turns on, and "Hoje" back', (tester) async {
      await pumpStep(tester);

      await tester.tap(find.text('Ontem'));
      await tester.pumpAndSettle();
      expect(selectedDate(tester), RecordDateOption.yesterday);

      await tester.tap(find.text('Hoje'));
      await tester.pumpAndSettle();
      expect(selectedDate(tester), RecordDateOption.today);
    });

    testWidgets('"Outra data" opens the date picker in pt-BR, up to today, '
        'and the picked day shows on the chip', (tester) async {
      await pumpStep(tester);

      await tester.tap(find.text('Outra data'));
      await tester.pumpAndSettle();

      expect(find.text('Selecione a data'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      final calendar = tester.widget<CalendarDatePicker>(
        find.byType(CalendarDatePicker),
      );
      expect(calendar.lastDate, DateTime(2026, 12, 13));

      await tester.tap(find.text('10'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(selectedDate(tester), RecordDateOption.other);
      expect(find.text('Qui, 10 de dez.'), findsOneWidget);
      expect(find.text('Outra data'), findsNothing);
    });

    testWidgets('cancelling the picker keeps the date', (tester) async {
      await pumpStep(tester);

      await tester.tap(find.text('Outra data'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(selectedDate(tester), RecordDateOption.today);
    });

    testWidgets('a saved record opens on its own day', (tester) async {
      await pumpStep(
        tester,
        recordDraft: OweRecordDraft.fromEntity(cinema),
        recordToEdit: cinema,
      );

      expect(find.text('Qua, 2 de dez.'), findsOneWidget);
    });
  });

  group('the balance panel', () {
    testWidgets('"Saldo com Ana Paula": now and after, with their phrases', (
      tester,
    ) async {
      await pumpStep(tester);

      expect(find.text('Saldo com Ana Paula'), findsOneWidget);
      expect(find.text('Agora'), findsOneWidget);
      expect(find.text('Depois'), findsOneWidget);
      expect(amount(9500), findsOneWidget);
      expect(amount(12700), findsOneWidget);
      expect(find.text('te deve'), findsNWidgets(2));
    });

    testWidgets('"Eu devo" can cross to "você deve"', (tester) async {
      await pumpStep(
        tester,
        recordDraft: draft(cents: 10000, oweType: OweType.credit),
      );

      expect(find.text('te deve'), findsOneWidget);
      expect(find.text('você deve'), findsOneWidget);
      expect(amount(500), findsOneWidget);
    });

    testWidgets('a zero balance reads "Quites, ninguém deve nada"', (
      tester,
    ) async {
      await pumpStep(
        tester,
        recordDraft: draft(cents: 9500, oweType: OweType.credit),
      );

      expect(find.text('Quites'), findsOneWidget);
      expect(find.text('ninguém deve nada'), findsOneWidget);
    });
  });

  group('"Anotar"', () {
    testWidgets('saves and hands what was saved to the caller', (tester) async {
      await pumpStep(tester);

      await tester.tap(find.text('Anotar'));
      await tester.pumpAndSettle();

      expect(saved, hasLength(1));
      expect(saved.single, isA<RecordAdded>());
      expect(saved.single.debtor, updatedAna);
      // The id it was saved under, for "Desfazer".
      expect(saved.single.record.id, 41);
    });

    testWidgets('is off while saving', (tester) async {
      final saving = Completer<Either<Failure, AddedMonetaryRecord>>();
      when(
        () => addRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).thenAnswer((_) => saving.future);
      await pumpStep(tester);

      await tester.tap(find.text('Anotar'));
      await tester.pump();

      expect(footerButton(tester).onPressed, isNull);

      saving.complete(Right((record: cinema, debtor: updatedAna)));
      await tester.pumpAndSettle();
      expect(saved, hasLength(1));
    });

    testWidgets('a failed save says so and lets the user try again', (
      tester,
    ) async {
      when(
        () => addRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).thenAnswer((_) async => const Left(DefaultFailure()));
      await pumpStep(tester);

      await tester.tap(find.text('Anotar'));
      await tester.pumpAndSettle();

      expect(find.text('Não foi possível anotar.'), findsOneWidget);
      expect(saved, isEmpty);
      expect(footerButton(tester).onPressed, isNotNull);
    });

    testWidgets('"Salvar alterações" saves an edit over the record', (
      tester,
    ) async {
      when(
        () => editRecord(
          newMonetaryRecord: any(named: 'newMonetaryRecord'),
          oldMonetaryRecord: any(named: 'oldMonetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).thenAnswer((_) async => Right(ana));
      await pumpStep(
        tester,
        recordDraft: OweRecordDraft.fromEntity(cinema),
        recordToEdit: cinema,
      );

      await tester.tap(footerButtonFinder());
      await tester.pumpAndSettle();

      verify(
        () => editRecord(
          newMonetaryRecord: cinema,
          oldMonetaryRecord: cinema,
          recordDebtor: ana,
        ),
      ).called(1);
      expect(
        saved.single,
        RecordEdited(record: cinema, previous: cinema, debtor: ana),
      );
    });
  });

  group('"Excluir", when editing (EditarRegistro)', () {
    final anaWithoutCinema = ana
        .copyWith(totalDebt: const Money(cents: 5000))
        .asRight();

    void stubRemove(Future<Either<Failure, Debtor>> Function() answer) {
      when(
        () => removeRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).thenAnswer((_) => answer());
    }

    testWidgets('deletes the record at once, with no dialog, and hands it to '
        'the caller with the new balance', (tester) async {
      stubRemove(() async => Right(anaWithoutCinema));
      await pumpEdit(tester, cents: 5400);

      await tester.tap(deleteButton());
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      verify(() => removeRecord(monetaryRecord: cinema, recordDebtor: ana))
          .called(1);
      expect(saved, [RecordDeleted(record: cinema, debtor: anaWithoutCinema)]);
    });

    testWidgets('both buttons are off while deleting', (tester) async {
      final deleting = Completer<Either<Failure, Debtor>>();
      stubRemove(() => deleting.future);
      await pumpEdit(tester);

      await tester.tap(deleteButton());
      await tester.pump();

      expect(tester.widget<TextButton>(deleteButton()).onPressed, isNull);
      expect(footerButton(tester).onPressed, isNull);

      deleting.complete(Right(anaWithoutCinema));
      await tester.pumpAndSettle();
      expect(saved, hasLength(1));
    });

    testWidgets('a failed delete says so, and the edit stays open', (
      tester,
    ) async {
      stubRemove(() async => const Left(DefaultFailure()));
      await pumpEdit(tester);

      await tester.tap(deleteButton());
      await tester.pumpAndSettle();

      expect(find.text('Não foi possível excluir a anotação.'), findsOneWidget);
      expect(saved, isEmpty);
      expect(tester.widget<TextButton>(deleteButton()).onPressed, isNotNull);
    });
  });

  group('"Antes" under the amount, when editing (EditarRegistro)', () {
    Finder inValueRow(Finder finder) => find.descendant(
      of: find.byType(RecordReviewValueRow),
      matching: finder,
    );

    testWidgets('shows the saved amount once the amount changed', (
      tester,
    ) async {
      await pumpEdit(tester, cents: 5400);

      expect(inValueRow(amount(5400)), findsOneWidget);
      expect(inValueRow(find.text('Antes: ${currency(4500)}')), findsOneWidget);
    });

    testWidgets('is not there while the amount is the saved one', (
      tester,
    ) async {
      await pumpEdit(tester);

      expect(find.textContaining('Antes'), findsNothing);
    });

    testWidgets('the balance: "Agora" as it is, "Depois" with the new amount '
        'in place of the saved one', (tester) async {
      await pumpEdit(tester, cents: 5400);

      final panel = find.byType(RecordBalancePreviewPanel);
      expect(
        find.descendant(of: panel, matching: amount(9500)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: panel, matching: amount(10400)),
        findsOneWidget,
      );
    });

    testWidgets('a payment edited to settle the balance has both notes', (
      tester,
    ) async {
      // Ana's R\$ 95,00 counts a R\$ 50,00 payment: without it R\$ 145,00.
      final payment = PaymentRecord(
        id: 8,
        amount: RecordAmount.create(const Money(cents: 5000)).asRight(),
        date: DateTime(2026, 12, 5, 10),
        paymentMethod: PaymentMethod.pix,
      );
      await pumpStep(
        tester,
        recordDraft: PaymentRecordDraft.fromEntity(payment)
            .copyWith(amount: const Money(cents: 14500)),
        recordToEdit: payment,
      );

      expect(
        inValueRow(find.text('Antes: ${currency(5000)} · Saldo inteiro')),
        findsOneWidget,
      );
    });
  });

  group('a payment (AnotarResumoPagou)', () {
    PaymentRecordDraft payment({int cents = 9500}) =>
        PaymentRecordDraft(amount: Money(cents: cents));

    RecordPaymentMethodButtons methodButtons(WidgetTester tester) =>
        tester.widget<RecordPaymentMethodButtons>(
          find.byType(RecordPaymentMethodButtons),
        );

    testWidgets('step 2 of 2: Valor, then Confira', (tester) async {
      await pumpStep(tester, recordDraft: payment());

      final stepper = tester.widget<RecordStepper>(find.byType(RecordStepper));
      expect(stepper.steps, [RecordStep.value, RecordStep.review]);
      expect(stepper.current, RecordStep.review);
      expect(find.text('Anotar'), findsOneWidget);
    });

    testWidgets('the card: "Me pagou", the amount with "Saldo inteiro", '
        '"Como" and "Quando", and no description', (tester) async {
      await pumpStep(tester, recordDraft: payment());

      final valueRow = find.byType(RecordReviewValueRow);
      expect(
        find.descendant(of: valueRow, matching: find.text('Me pagou')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: valueRow, matching: amount(9500)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: valueRow, matching: find.text('Saldo inteiro')),
        findsOneWidget,
      );
      expect(find.text('Como'), findsOneWidget);
      expect(find.text('Pix'), findsOneWidget);
      expect(find.text('Dinheiro'), findsOneWidget);
      expect(find.text('Quando'), findsOneWidget);
      expect(find.byType(RecordReviewDescriptionRow), findsNothing);
      expect(find.byTooltip('Salvar como favorita'), findsNothing);
    });

    testWidgets('a payment of part of the balance has no "Saldo inteiro"', (
      tester,
    ) async {
      await pumpStep(tester, recordDraft: payment(cents: 5000));

      expect(find.text('Saldo inteiro'), findsNothing);
    });

    testWidgets('"Como" starts on the last method used, and a tap changes it', (
      tester,
    ) async {
      when(() => loadLastPaymentMethod())
          .thenAnswer((_) async => const Right(PaymentMethod.cash));
      await pumpStep(tester, recordDraft: payment());

      expect(methodButtons(tester).selected, PaymentMethod.cash);

      await tester.tap(find.text('Pix'));
      await tester.pumpAndSettle();

      expect(methodButtons(tester).selected, PaymentMethod.pix);
    });

    testWidgets('"Anotar" is off until the last method used is known', (
      tester,
    ) async {
      final reading = Completer<Either<Failure, PaymentMethod?>>();
      when(() => loadLastPaymentMethod()).thenAnswer((_) => reading.future);
      await pumpStep(tester, recordDraft: payment());

      expect(methodButtons(tester).selected, isNull);
      expect(footerButton(tester).onPressed, isNull);

      reading.complete(const Right(PaymentMethod.pix));
      await tester.pumpAndSettle();

      expect(footerButton(tester).onPressed, isNotNull);
    });

    testWidgets('the balance goes from "te deve" to "Quites, ninguém deve '
        'nada"', (tester) async {
      await pumpStep(tester, recordDraft: payment());

      final panel = find.byType(RecordBalancePreviewPanel);
      expect(
        find.descendant(of: panel, matching: find.text('Saldo com Ana Paula')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: panel, matching: amount(9500)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: panel, matching: find.text('te deve')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: panel, matching: find.text('Quites')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: panel, matching: find.text('ninguém deve nada')),
        findsOneWidget,
      );
    });

    testWidgets('"Anotar" saves the payment with its method', (tester) async {
      await pumpStep(tester, recordDraft: payment());
      await tester.tap(find.text('Dinheiro'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Anotar'));
      await tester.pumpAndSettle();

      final record = saved.single.record as PaymentRecord;
      expect(record.paymentMethod, PaymentMethod.cash);
      expect(record.amount.value, const Money(cents: 9500));
      expect(record.date, now);
    });

    testWidgets('editing: "Editar anotação", the saved method on, and '
        '"Excluir" beside "Salvar alterações"', (tester) async {
      final pixPayment = PaymentRecord(
        id: 8,
        amount: RecordAmount.create(const Money(cents: 5000)).asRight(),
        date: DateTime(2026, 12, 5, 10),
        paymentMethod: PaymentMethod.pix,
      );
      await pumpStep(
        tester,
        recordDraft: PaymentRecordDraft.fromEntity(pixPayment),
        recordToEdit: pixPayment,
      );

      expect(find.text('Editar anotação'), findsOneWidget);
      expect(find.byType(RecordStepper), findsNothing);
      expect(footer(tester).label, 'Salvar alterações');
      expect(find.text('Excluir'), findsOneWidget);
      expect(methodButtons(tester).selected, PaymentMethod.pix);
      expect(selectedDate(tester), RecordDateOption.other);
      verifyNever(() => loadLastPaymentMethod());
    });
  });

  group('"Repetir" (AnotarRepeticao, AnotarResumoRepete)', () {
    final repeatRow = find.byType(RecordReviewRepeatRow);
    final sheet = find.byType(RepeatRecordSheet);
    Finder inSheet(Finder finder) =>
        find.descendant(of: sheet, matching: finder);

    Future<void> openSheet(WidgetTester tester) async {
      await tester.ensureVisible(repeatRow);
      await tester.tap(repeatRow);
      await tester.pumpAndSettle();
    }

    Future<void> chooseInSheet(WidgetTester tester, String option) async {
      await tester.tap(inSheet(find.text(option)));
      await tester.pumpAndSettle();
    }

    Future<void> tapDone(WidgetTester tester) async {
      await tester.tap(inSheet(find.text('Pronto')));
      await tester.pumpAndSettle();
    }

    String note(WidgetTester tester) => tester
        .widget<RecordBalancePreviewPanel>(
          find.byType(RecordBalancePreviewPanel),
        )
        .note!;

    testWidgets('a new debt reads "Não repete", with no note under the '
        'balance', (tester) async {
      await pumpStep(tester);

      expect(
        find.descendant(of: repeatRow, matching: find.text('Não repete')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<RecordBalancePreviewPanel>(
              find.byType(RecordBalancePreviewPanel),
            )
            .note,
        isNull,
      );
    });

    testWidgets('the sheet is titled by the record\'s day, explains itself and '
        'offers the three choices', (tester) async {
      await pumpStep(tester);

      await openSheet(tester);

      expect(inSheet(find.text('Repetir todo dia 13')), findsOneWidget);
      expect(
        inSheet(
          find.text(
            'A cada mês, no dia 13, o app cria esta anotação de novo. Ela '
            'aparece quando você abrir o app.',
          ),
        ),
        findsOneWidget,
      );
      expect(inSheet(find.text('Não repetir')), findsOneWidget);
      expect(
        inSheet(find.text('Todo mês, sem data para acabar')),
        findsOneWidget,
      );
      expect(inSheet(find.text('Ex.: streaming, mensalidade')), findsOneWidget);
      expect(
        inSheet(find.text('Todo mês, por um número de meses')),
        findsOneWidget,
      );
      expect(
        inSheet(find.text('Ex.: compra parcelada no seu cartão')),
        findsOneWidget,
      );
      // The stepper shows only for a number of months.
      expect(inSheet(find.text('12 meses')), findsNothing);
    });

    testWidgets('"por um número de meses" starts at 12; − twice makes 10, with '
        'the last date and the total', (tester) async {
      await pumpStep(tester);
      await openSheet(tester);

      await chooseInSheet(tester, 'Todo mês, por um número de meses');
      expect(inSheet(find.text('12 meses')), findsOneWidget);

      await tester.tap(inSheet(find.byTooltip('Menos um mês')));
      await tester.pump();
      await tester.tap(inSheet(find.byTooltip('Menos um mês')));
      await tester.pumpAndSettle();

      expect(inSheet(find.text('10 meses')), findsOneWidget);
      expect(
        inSheet(
          find.text(
            'Última: 13 de setembro de 2027 · total ${currency(32000)}',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the count never goes below 2', (tester) async {
      await pumpStep(tester);
      await openSheet(tester);
      await chooseInSheet(tester, 'Todo mês, por um número de meses');

      for (var i = 0; i < 12; i++) {
        await tester.tap(
          inSheet(find.byTooltip('Menos um mês')),
          warnIfMissed: false,
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(inSheet(find.text('2 meses')), findsOneWidget);
      final minus = tester.widget<IconButton>(
        find.ancestor(
          of: inSheet(find.byIcon(Icons.remove)),
          matching: find.byType(IconButton),
        ),
      );
      expect(minus.onPressed, isNull);
    });

    testWidgets('"Pronto" brings the rule to the row and the note to the '
        'balance', (tester) async {
      await pumpStep(tester);
      await openSheet(tester);
      await chooseInSheet(tester, 'Todo mês, por um número de meses');
      await tester.tap(inSheet(find.byTooltip('Menos um mês')));
      await tester.pump();
      await tester.tap(inSheet(find.byTooltip('Menos um mês')));
      await tapDone(tester);

      expect(sheet, findsNothing);
      expect(
        find.descendant(
          of: repeatRow,
          matching: find.text('Todo dia 13 · por 10 meses'),
        ),
        findsOneWidget,
      );
      expect(
        note(tester),
        'Depois, mais ${currency(3200)} todo dia 13, até 13 de setembro de '
        '2027 (10 de 10).',
      );
      expect(find.text(note(tester)), findsOneWidget);
    });

    testWidgets('with no end, the row and the note say so', (tester) async {
      await pumpStep(tester);
      await openSheet(tester);
      await chooseInSheet(tester, 'Todo mês, sem data para acabar');
      await tapDone(tester);

      expect(
        find.descendant(
          of: repeatRow,
          matching: find.text('Todo dia 13 · sem data para acabar'),
        ),
        findsOneWidget,
      );
      expect(
        note(tester),
        'Depois, mais ${currency(3200)} todo dia 13, sem data para acabar.',
      );
    });

    testWidgets('closing the sheet with ✕ changes nothing', (tester) async {
      await pumpStep(tester);
      await openSheet(tester);
      await chooseInSheet(tester, 'Todo mês, sem data para acabar');

      await tester.tap(inSheet(find.byTooltip('Fechar')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: repeatRow, matching: find.text('Não repete')),
        findsOneWidget,
      );
    });

    testWidgets('reopening the sheet starts on the choice made', (
      tester,
    ) async {
      await pumpStep(tester);
      await openSheet(tester);
      await chooseInSheet(tester, 'Todo mês, por um número de meses');
      await tester.tap(inSheet(find.byTooltip('Mais um mês')));
      await tapDone(tester);

      await openSheet(tester);

      expect(inSheet(find.text('13 meses')), findsOneWidget);
    });

    testWidgets('a saved record has no "Repetir"', (tester) async {
      await pumpStep(
        tester,
        recordDraft: OweRecordDraft.fromEntity(cinema),
        recordToEdit: cinema,
      );

      expect(repeatRow, findsNothing);
      expect(find.text('Repetir'), findsNothing);
    });

    testWidgets('a payment has no "Repetir"', (tester) async {
      await pumpStep(
        tester,
        recordDraft: PaymentRecordDraft(amount: const Money(cents: 9500)),
      );

      expect(repeatRow, findsNothing);
    });
  });

  group('a record a recurrence created (EditarOcorrencia)', () {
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
      lastGeneratedPeriod: YearMonth(2026, 12),
    ).asRight();
    final december = OweRecord.create(
      id: 9,
      amount: RecordAmount.create(const Money(cents: 1500)).asRight(),
      description: 'Streaming',
      date: DateTime(2026, 12, 10),
      oweType: OweType.debt,
      recurrenceId: 3,
      recurrencePeriod: YearMonth(2026, 12),
    ).asRight();
    const note =
        'Esta anotação veio da repetição Streaming (todo dia 10). Mudar aqui '
        'vale só para ela.';

    Future<void> pumpOccurrence(
      WidgetTester tester, {
      RecurringOweRecord? sourceRecurrence,
    }) => pumpStep(
      tester,
      recordDraft: OweRecordDraft.fromEntity(december),
      recordToEdit: december,
      sourceRecurrence: sourceRecurrence ?? streaming,
    );

    testWidgets('a note above the card names the recurrence, in bold, and '
        'says the edit is for this record only', (tester) async {
      await pumpOccurrence(tester);

      final noteFinder = find.byType(SourceRecurrenceNote);
      expect(noteFinder, findsOneWidget);
      expect(find.text(note, findRichText: true), findsOneWidget);
      final rich = tester.widget<RichText>(
        find.descendant(
          of: noteFinder,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is RichText &&
                widget.text.toPlainText().startsWith('Esta anotação'),
          ),
        ),
      );
      TextSpan? name;
      rich.text.visitChildren((span) {
        if (span is TextSpan && span.text == 'Streaming') name = span;
        return name == null;
      });
      expect(name?.style?.fontWeight, FontWeight.w600);
      expect(find.text('Editar a repetição'), findsOneWidget);
      // Above the card.
      expect(
        tester.getTopLeft(noteFinder).dy,
        lessThan(tester.getTopLeft(find.byType(RecordSummaryCard)).dy),
      );
    });

    testWidgets('one with no description is "uma repetição"', (tester) async {
      final unnamed = streaming
          .edit(
            amount: streaming.amount,
            description: null,
            dayOfMonth: 10,
            occurrences: null,
          )
          .asRight();

      await pumpOccurrence(tester, sourceRecurrence: unnamed);

      expect(
        find.text(
          'Esta anotação veio de uma repetição (todo dia 10). Mudar aqui vale '
          'só para ela.',
          findRichText: true,
        ),
        findsOneWidget,
      );
    });

    testWidgets('an ended recurrence can\'t be edited: no link', (
      tester,
    ) async {
      await pumpOccurrence(
        tester,
        sourceRecurrence: streaming.end(DateTime(2026, 12, 11)).asRight(),
      );

      expect(find.byType(SourceRecurrenceNote), findsOneWidget);
      expect(find.text('Editar a repetição'), findsNothing);
    });

    testWidgets('a record of no recurrence has no note', (tester) async {
      await pumpStep(
        tester,
        recordDraft: OweRecordDraft.fromEntity(cinema),
        recordToEdit: cinema,
      );

      expect(find.byType(SourceRecurrenceNote), findsNothing);
    });

    testWidgets('"Editar a repetição" opens it; saved, the note follows', (
      tester,
    ) async {
      final editRecurrence = MockEditRecurringOweRecord();
      final renamed = streaming
          .edit(
            amount: streaming.amount,
            description: 'Netflix',
            dayOfMonth: 12,
            occurrences: null,
          )
          .asRight();
      registerFallbackValue(streaming);
      registerFallbackValue(streaming.amount);
      when(
        () => editRecurrence(
          recurrence: any(named: 'recurrence'),
          amount: any(named: 'amount'),
          description: any(named: 'description'),
          dayOfMonth: any(named: 'dayOfMonth'),
          occurrences: any(named: 'occurrences'),
        ),
      ).thenAnswer((_) async => Right(renamed));
      getIt.registerFactoryParam<
        EditRecurringRecordBloc,
        RecurringOweRecord,
        void
      >(
        (recurrence, _) => EditRecurringRecordBloc(
          recurrence: recurrence,
          editRecurringOweRecord: editRecurrence,
          endRecurringOweRecord: MockEndRecurringOweRecord(),
          now: () => now,
        ),
      );
      await pumpOccurrence(tester);

      await tester.tap(find.text('Editar a repetição'));
      await tester.pumpAndSettle();
      expect(find.byType(EditRecurringRecordPage), findsOneWidget);

      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect(find.byType(EditRecurringRecordPage), findsNothing);
      expect(find.text('Repetição salva'), findsOneWidget);
      expect(
        find.text(
          'Esta anotação veio da repetição Netflix (todo dia 12). Mudar aqui '
          'vale só para ela.',
          findRichText: true,
        ),
        findsOneWidget,
      );
      // The record itself is untouched.
      expect(saved, isEmpty);
    });
  });

  // Last in the file: it loads Inter, which then stays loaded, so the tests
  // above keep the test font, whose glyphs are all 1em wide.
  group('the edit footer in Inter, on a 360 dp wide phone', () {
    setUpAll(() async {
      final inter = FontLoader('Inter')
        ..addFont(rootBundle.load('assets/fonts/Inter[opsz,wght].ttf'));
      await inter.load();
    });

    Future<void> pumpNarrowEdit(WidgetTester tester) async {
      await pumpEdit(tester);
      tester.view.physicalSize = const Size(360, 780);
      await tester.pumpAndSettle();
    }

    testWidgets('"Salvar alterações" fits beside "Excluir"', (tester) async {
      await pumpNarrowEdit(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Salvar alterações'), findsOneWidget);
      expect(find.text('Excluir'), findsOneWidget);
    });

    testWidgets('at 1.3× text it is "Salvar", still on one line', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpNarrowEdit(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Salvar alterações'), findsNothing);
      expect(find.text('Salvar'), findsOneWidget);
      expect(find.text('Excluir'), findsOneWidget);
    });
  });
}
