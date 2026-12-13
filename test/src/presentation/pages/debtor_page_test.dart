import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/use_cases/debtor/edit_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/debtor/remove_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/add_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/edit_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/blocs/debtor/debtor_bloc.dart';
import 'package:owe_me/src/presentation/blocs/edit_person/edit_person_bloc.dart';
import 'package:owe_me/src/presentation/blocs/home_debtors/home_debtors_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/value_step/record_value_step_bloc.dart';
import 'package:owe_me/src/presentation/blocs/set_owe_record/info_review/set_owe_record_info_review_bloc.dart';
import 'package:owe_me/src/presentation/blocs/set_payment_record/info_review/set_payment_record_info_review_bloc.dart';
import 'package:owe_me/src/presentation/containers/home_container.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/pages/debtor_page.dart';
import 'package:owe_me/src/presentation/pages/home_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_value_step_page.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_amount_field.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/history/history_month.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/person_balance_card.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/remove_debtor_monetary_record_confirmation_dialog.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/delete_person_dialog.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/edit_person_sheet.dart';
import 'package:owe_me/src/presentation/widgets/shared/owe_me_amount_text_form_field.dart';
import 'package:owe_me/src/presentation/widgets/shared/owe_me_date_picker.dart';
import 'package:owe_me/src/presentation/widgets/shared/new_record_fab.dart';

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockLoadDebtorMonetaryRecordHistory extends Mock
    implements LoadDebtorMonetaryRecordHistory {}

class MockEditDebtor extends Mock implements EditDebtor {}

class MockRemoveDebtor extends Mock implements RemoveDebtor {}

class MockRemoveMonetaryRecordAndUpdateDebtor extends Mock
    implements RemoveMonetaryRecordAndUpdateDebtor {}

class MockAddMonetaryRecordAndUpdateDebtor extends Mock
    implements AddMonetaryRecordAndUpdateDebtor {}

class MockEditMonetaryRecordAndUpdateDebtor extends Mock
    implements EditMonetaryRecordAndUpdateDebtor {}

class MockLoadDebtorRecurringOweRecords extends Mock
    implements LoadDebtorRecurringOweRecords {}

void main() {
  final getIt = GetIt.instance;

  final lunchDebt = OweRecord.create(
    id: 7,
    amount: RecordAmount.create(const Money(cents: 2500)).asRight(),
    description: 'Almoço',
    date: DateTime(2025, 1, 10),
    oweType: OweType.debt,
  ).asRight();

  final pixPayment = PaymentRecord(
    id: 8,
    amount: RecordAmount.create(const Money(cents: 1000)).asRight(),
    date: DateTime(2025, 1, 10),
    paymentMethod: PaymentMethod.pix,
  );

  // Stands in for the debtor row in the database: editing overwrites it,
  // deleting removes it, and loading the debtors reads it back.
  late Debtor storedDebtor;
  late bool storedDebtorDeleted;
  // Stands in for the debtor's records in the database.
  late List<MonetaryRecord> storedRecords;
  late MockEditMonetaryRecordAndUpdateDebtor editMonetaryRecord;
  late MockRemoveMonetaryRecordAndUpdateDebtor removeMonetaryRecord;

  setUpAll(() {
    registerFallbackValue(Debtor.create(nickname: 'Fallback').asRight());
    registerFallbackValue(pixPayment);
  });

  setUp(() {
    storedDebtor = Debtor.create(
      id: 1,
      nickname: 'Ana',
      totalDebt: const Money(cents: 1000),
    ).asRight();
    storedDebtorDeleted = false;
    storedRecords = [];

    final loadDebtors = MockLoadDebtors();
    when(
      () => loadDebtors(),
    ).thenAnswer((_) async => Right([if (!storedDebtorDeleted) storedDebtor]));

    final editDebtor = MockEditDebtor();
    when(() => editDebtor(debtor: any(named: 'debtor')))
        .thenAnswer((invocation) async {
          storedDebtor = invocation.namedArguments[#debtor] as Debtor;
          return const Right(null);
        });

    final removeDebtor = MockRemoveDebtor();
    when(() => removeDebtor(debtor: any(named: 'debtor')))
        .thenAnswer((_) async {
          storedDebtorDeleted = true;
          return const Right(null);
        });

    final loadRecurrences = MockLoadDebtorRecurringOweRecords();
    when(() => loadRecurrences(any())).thenAnswer((_) async => const Right([]));

    final loadHistory = MockLoadDebtorMonetaryRecordHistory();
    when(() => loadHistory(any()))
        .thenAnswer((_) async => Right(storedRecords));

    editMonetaryRecord = MockEditMonetaryRecordAndUpdateDebtor();
    when(
      () => editMonetaryRecord(
        newMonetaryRecord: any(named: 'newMonetaryRecord'),
        oldMonetaryRecord: any(named: 'oldMonetaryRecord'),
        recordDebtor: any(named: 'recordDebtor'),
      ),
    ).thenAnswer((_) async => Right(storedDebtor));

    removeMonetaryRecord = MockRemoveMonetaryRecordAndUpdateDebtor();
    when(
      () => removeMonetaryRecord(
        monetaryRecord: any(named: 'monetaryRecord'),
        recordDebtor: any(named: 'recordDebtor'),
      ),
    ).thenAnswer((invocation) async {
      final record =
          invocation.namedArguments[#monetaryRecord] as MonetaryRecord;
      storedRecords = [...storedRecords]..remove(record);
      storedDebtor = Debtor.create(
        id: storedDebtor.id,
        nickname: storedDebtor.nickname,
        totalDebt: record.revertAmountFromTotalDebt(storedDebtor.totalDebt),
      ).asRight();
      return Right(storedDebtor);
    });

    getIt
      ..registerFactory<HomeDebtorsBloc>(
        () => HomeDebtorsBloc(loadDebtors: loadDebtors),
      )
      ..registerFactory<DebtorBloc>(
        () => DebtorBloc(
          loadDebtorMonetaryRecordHistory: loadHistory,
          removeMonetaryRecordAndUpdateDebtor: removeMonetaryRecord,
        ),
      )
      ..registerFactoryParam<RecordValueStepBloc, RecordValueStepSetup, void>(
        (setup, _) =>
            RecordValueStepBloc(setup: setup, loadDebtors: loadDebtors),
      )
      ..registerFactory<EditPersonBloc>(
        () => EditPersonBloc(
          editDebtor: editDebtor,
          removeDebtor: removeDebtor,
          loadDebtors: loadDebtors,
          loadDebtorMonetaryRecordHistory: loadHistory,
          loadDebtorRecurringOweRecords: loadRecurrences,
        ),
      )
      ..registerFactory<SetOweRecordInfoReviewBloc>(
        () => SetOweRecordInfoReviewBloc(
          addMonetaryRecordAndUpdateDebtor:
              MockAddMonetaryRecordAndUpdateDebtor(),
          editMonetaryRecordAndUpdateDebtor: editMonetaryRecord,
        ),
      )
      ..registerFactory<SetPaymentRecordInfoReviewBloc>(
        () => SetPaymentRecordInfoReviewBloc(
          addMonetaryRecordAndUpdateDebtor:
              MockAddMonetaryRecordAndUpdateDebtor(),
          editMonetaryRecordAndUpdateDebtor: editMonetaryRecord,
        ),
      );
  });

  tearDown(() => getIt.reset());

  /// Starts the app on Home and opens Ana's page, the way the user gets there.
  Future<void> openAnasPage(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: OweMeTheme.light, home: const HomeContainer()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
  }

  /// Opens the record titled [title] from the history, expanding its month
  /// first when it is an older, collapsed one.
  Future<void> openRecord(WidgetTester tester, String title) async {
    if (find.text(title).evaluate().isEmpty) {
      await tester.tap(find.byType(HistoryCollapsedMonth).first);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  /// The pencil on the review card row that reads [rowText].
  Finder pencilOfRow(String rowText) => find.descendant(
    of: find.ancestor(of: find.text(rowText), matching: find.byType(Row)).first,
    matching: find.byIcon(Icons.edit),
  );

  String currency(int cents) =>
      MoneyFormatter.toStringCurrency(Money(cents: cents));

  group('Editing the person', () {
    /// Taps the pencil in the app bar, which opens the "Editar pessoa" sheet.
    Future<void> openEditSheet(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Editar pessoa'));
      await tester.pumpAndSettle();
    }

    testWidgets('the app bar has the pencil instead of the ⋮ menu', (
      tester,
    ) async {
      await openAnasPage(tester);

      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.more_vert),
        ),
        findsNothing,
      );
      await openEditSheet(tester);
      expect(find.byType(EditPersonSheet), findsOneWidget);
    });

    testWidgets(
      'When the user renames the person and goes back, Home shows the new nickname',
      (tester) async {
        await openAnasPage(tester);

        await openEditSheet(tester);
        await tester.enterText(
          find.descendant(
            of: find.byType(EditPersonSheet),
            matching: find.byType(TextField),
          ),
          'Bia',
        );
        await tester.tap(find.text('Salvar'));
        await tester.pumpAndSettle();

        expect(find.byType(EditPersonSheet), findsNothing);
        expect(find.text('Pessoa editada com sucesso'), findsOneWidget);
        expect(find.byType(DebtorPage), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.text('Bia'), findsOneWidget);
        expect(find.text('Ana'), findsNothing);
      },
    );

    testWidgets(
      'When the user deletes the person, it returns to Home without them',
      (tester) async {
        await openAnasPage(tester);

        await openEditSheet(tester);
        await tester.tap(find.text('Excluir Ana'));
        await tester.pumpAndSettle();
        expect(find.byType(DeletePersonDialog), findsOneWidget);
        expect(find.text('Excluir Ana?'), findsOneWidget);

        await tester.tap(find.text('Excluir'));
        await tester.pumpAndSettle();

        expect(find.byType(DebtorPage), findsNothing);
        expect(find.byType(HomePage), findsOneWidget);
        expect(find.text('Pessoa excluída com sucesso'), findsOneWidget);
        expect(find.text('Ana'), findsNothing);
        // Home is the only route left: there is nothing to go back to.
        expect(
          Navigator.of(tester.element(find.byType(HomePage))).canPop(),
          isFalse,
        );
      },
    );

    testWidgets('Cancelling the delete dialog keeps the person and the sheet', (
      tester,
    ) async {
      await openAnasPage(tester);

      await openEditSheet(tester);
      await tester.tap(find.text('Excluir Ana'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.byType(DeletePersonDialog), findsNothing);
      expect(find.byType(EditPersonSheet), findsOneWidget);
      expect(storedDebtorDeleted, isFalse);
    });
  });

  group('Editing a debt', () {
    setUp(() => storedRecords = [lunchDebt]);

    testWidgets(
      'opens on the review with the record, and changing only the date saves '
      'the record with only the date changed',
      (tester) async {
        await openAnasPage(tester);

        await openRecord(tester, 'Almoço');

        expect(find.text('Confira as Informações'), findsOneWidget);
        expect(find.text('Ana tem este débito com você'), findsOneWidget);
        expect(find.text('Valor: ${currency(2500)}'), findsOneWidget);
        expect(find.text('Descrição: Almoço'), findsOneWidget);
        expect(find.text('Data: 10/01/2025'), findsOneWidget);

        await tester.tap(pencilOfRow('Data: 10/01/2025'));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(OweMeDatePicker),
            matching: find.text('10/01/2025'),
          ),
          findsOneWidget,
        );
        await tester.tap(find.byType(OweMeDatePicker));
        await tester.pumpAndSettle();
        await tester.tap(find.text('15'));
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Salvar alterações'));
        await tester.pumpAndSettle();

        expect(find.text('Confira as Informações'), findsOneWidget);
        expect(find.text('Valor: ${currency(2500)}'), findsOneWidget);
        expect(find.text('Descrição: Almoço'), findsOneWidget);
        expect(find.text('Data: 15/01/2025'), findsOneWidget);

        await tester.tap(find.text('Salvar alterações'));
        await tester.pumpAndSettle();

        final savedRecord = verify(
          () => editMonetaryRecord(
            newMonetaryRecord: captureAny(named: 'newMonetaryRecord'),
            oldMonetaryRecord: any(
              named: 'oldMonetaryRecord',
              that: equals(lunchDebt),
            ),
            recordDebtor: any(named: 'recordDebtor'),
          ),
        ).captured.single;
        expect(
          savedRecord,
          lunchDebt.copyWith(date: DateTime(2025, 1, 15)).asRight(),
        );

        // Same landing as before: the debtor page on top of a fresh Home.
        expect(find.text('Débito atualizado com sucesso.'), findsOneWidget);
        expect(find.byType(DebtorPage), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);
      },
    );

    testWidgets(
      'the amount pencil opens the first step with Ana fixed, and the new '
      'amount comes back to the review',
      (tester) async {
        await openAnasPage(tester);
        await openRecord(tester, 'Almoço');

        await tester.tap(pencilOfRow('Valor: ${currency(2500)}'));
        await tester.pumpAndSettle();

        expect(find.text('Editar anotação'), findsOneWidget);
        expect(find.text('Quem te deve?'), findsOneWidget);
        expect(find.text('Ana'), findsOneWidget);
        expect(find.text('Nova pessoa'), findsNothing);
        await tester.enterText(
          find.descendant(
            of: find.byType(RecordAmountField),
            matching: find.byType(TextField),
          ),
          '3200',
        );
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        expect(find.text('Confira as Informações'), findsOneWidget);
        expect(find.text('Valor: ${currency(3200)}'), findsOneWidget);
        expect(find.text('Descrição: Almoço'), findsOneWidget);
        expect(find.text('Data: 10/01/2025'), findsOneWidget);

        await tester.tap(find.text('Salvar alterações'));
        await tester.pumpAndSettle();

        final savedRecord = verify(
          () => editMonetaryRecord(
            newMonetaryRecord: captureAny(named: 'newMonetaryRecord'),
            oldMonetaryRecord: any(
              named: 'oldMonetaryRecord',
              that: equals(lunchDebt),
            ),
            recordDebtor: any(named: 'recordDebtor'),
          ),
        ).captured.single;
        expect(
          savedRecord,
          lunchDebt
              .copyWith(
                amount: RecordAmount.create(const Money(cents: 3200)).asRight(),
              )
              .asRight(),
        );
      },
    );

    testWidgets(
      'going back from the review without saving returns to the debtor page '
      'and saves nothing',
      (tester) async {
        await openAnasPage(tester);
        await openRecord(tester, 'Almoço');

        // Edit a field first, so the review was replaced once on the way.
        await tester.tap(pencilOfRow('Data: 10/01/2025'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(OweMeDatePicker));
        await tester.pumpAndSettle();
        await tester.tap(find.text('15'));
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Salvar alterações'));
        await tester.pumpAndSettle();

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byType(DebtorPage), findsOneWidget);
        verifyNever(
          () => editMonetaryRecord(
            newMonetaryRecord: any(named: 'newMonetaryRecord'),
            oldMonetaryRecord: any(named: 'oldMonetaryRecord'),
            recordDebtor: any(named: 'recordDebtor'),
          ),
        );
      },
    );
  });

  group('Editing a payment', () {
    setUp(() => storedRecords = [pixPayment]);

    testWidgets(
      'opens on the review with the record, and changing only the amount '
      'saves the record with only the amount changed',
      (tester) async {
        await openAnasPage(tester);

        await openRecord(tester, 'Me pagou');

        expect(find.text('Confira as Informações'), findsOneWidget);
        expect(find.text('Quem te pagou: Ana'), findsOneWidget);
        expect(find.text('Valor: ${currency(1000)}'), findsOneWidget);
        expect(find.text('Método de pagamento: Pix'), findsOneWidget);
        expect(find.text('Data: 10/01/2025'), findsOneWidget);

        await tester.tap(pencilOfRow('Valor: ${currency(1000)}'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(OweMeAmountTextFormField), '5000');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Salvar alterações'));
        await tester.pumpAndSettle();

        expect(find.text('Confira as Informações'), findsOneWidget);
        expect(find.text('Valor: ${currency(5000)}'), findsOneWidget);
        expect(find.text('Método de pagamento: Pix'), findsOneWidget);
        expect(find.text('Data: 10/01/2025'), findsOneWidget);

        await tester.tap(find.text('Salvar alterações'));
        await tester.pumpAndSettle();

        final savedRecord = verify(
          () => editMonetaryRecord(
            newMonetaryRecord: captureAny(named: 'newMonetaryRecord'),
            oldMonetaryRecord: any(
              named: 'oldMonetaryRecord',
              that: equals(pixPayment),
            ),
            recordDebtor: any(named: 'recordDebtor'),
          ),
        ).captured.single;
        expect(
          savedRecord,
          pixPayment.copyWith(
            amount: RecordAmount.create(const Money(cents: 5000)).asRight(),
          ),
        );

        // Same landing as before: the debtor page on top of a fresh Home.
        expect(find.text('Pagamento atualizado com sucesso.'), findsOneWidget);
        expect(find.byType(DebtorPage), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);
      },
    );

    testWidgets(
      'going back from the review without saving returns to the debtor page '
      'and saves nothing',
      (tester) async {
        await openAnasPage(tester);
        await openRecord(tester, 'Me pagou');

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byType(DebtorPage), findsOneWidget);
        verifyNever(
          () => editMonetaryRecord(
            newMonetaryRecord: any(named: 'newMonetaryRecord'),
            oldMonetaryRecord: any(named: 'oldMonetaryRecord'),
            recordDebtor: any(named: 'recordDebtor'),
          ),
        );
      },
    );
  });

  group('The page', () {
    testWidgets('shows the balance as a sentence, and no quick actions', (
      tester,
    ) async {
      await openAnasPage(tester);

      expect(find.byType(PersonBalanceCard), findsOneWidget);
      expect(find.text('Ana te deve'), findsOneWidget);
      expect(find.text('Histórico'), findsOneWidget);
      for (final oldAction in ['Pagamento', 'Crédito', 'Débito']) {
        expect(find.text(oldAction), findsNothing);
      }
    });
  });

  group('The history', () {
    final now = DateTime.now();
    var nextId = 100;

    OweRecord debt(String description, DateTime date) => OweRecord.create(
      id: nextId++,
      amount: RecordAmount.create(const Money(cents: 1000)).asRight(),
      description: description,
      date: date,
      oweType: OweType.debt,
    ).asRight();

    // Day 1, so it is never after today.
    final thisMonth = DateTime(now.year, now.month, 1);
    final lastMonth = DateTime(now.year, now.month - 1, 5);
    final threeMonthsAgo = DateTime(now.year, now.month - 3, 5);

    testWidgets(
      'groups the records by month: this month and the last are open, an '
      'older one is a collapsed row',
      (tester) async {
        storedRecords = [
          debt('Cinema', thisMonth),
          debt('Pizza', lastMonth),
          debt('Ingresso', threeMonthsAgo),
        ];
        await openAnasPage(tester);

        final headers = tester
            .widgetList<HistoryMonthHeader>(find.byType(HistoryMonthHeader))
            .map((header) => header.summary.month);
        expect(headers, [
          YearMonth.fromDate(thisMonth),
          YearMonth.fromDate(lastMonth),
        ]);
        expect(find.text('Cinema'), findsOneWidget);
        expect(find.text('Pizza'), findsOneWidget);
        final collapsed = tester.widget<HistoryCollapsedMonth>(
          find.byType(HistoryCollapsedMonth),
        );
        expect(collapsed.summary.month, YearMonth.fromDate(threeMonthsAgo));
        expect(find.text('Ingresso'), findsNothing);
      },
    );

    testWidgets(
      'tapping a collapsed month shows its records, and tapping its header '
      'hides them again',
      (tester) async {
        storedRecords = [
          debt('Cinema', thisMonth),
          debt('Ingresso', threeMonthsAgo),
        ];
        await openAnasPage(tester);

        await tester.tap(find.byType(HistoryCollapsedMonth));
        await tester.pumpAndSettle();

        expect(find.text('Ingresso'), findsOneWidget);
        expect(find.byType(HistoryCollapsedMonth), findsNothing);
        expect(find.byType(HistoryMonthHeader), findsNWidgets(2));

        await tester.tap(find.byIcon(Icons.expand_less));
        await tester.pumpAndSettle();

        expect(find.text('Ingresso'), findsNothing);
        expect(find.byType(HistoryCollapsedMonth), findsOneWidget);
      },
    );

    testWidgets('with no records, says nothing was noted with Ana', (
      tester,
    ) async {
      await openAnasPage(tester);

      expect(find.text('Nada anotado com Ana'), findsOneWidget);
      expect(
        find.text('Quando comprar algo para Ana, toque em Anotar.'),
        findsOneWidget,
      );
    });

    testWidgets('the rows have no ⋮ menu', (tester) async {
      storedRecords = [debt('Cinema', thisMonth)];
      await openAnasPage(tester);

      expect(find.byIcon(Icons.more_vert), findsNothing);
    });

    // Each glyph of the test font is 1 em wide, so the legacy remove
    // dialog's buttons overflow their row by a few pixels; with real fonts
    // they fit. Shrink the text so layout errors don't drown out the tests.
    void shrinkText(WidgetTester tester) {
      tester.platformDispatcher.textScaleFactorTestValue = 0.75;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    testWidgets(
      'long-pressing a record asks before removing it, and confirming '
      'removes it',
      (tester) async {
        shrinkText(tester);
        final cinema = debt('Cinema', thisMonth);
        storedRecords = [cinema];
        await openAnasPage(tester);

        await tester.longPress(find.text('Cinema'));
        await tester.pumpAndSettle();
        expect(
          find.byType(RemoveDebtorMonetaryRecordConfirmationDialog),
          findsOneWidget,
        );

        await tester.tap(find.text('Excluir'));
        await tester.pumpAndSettle();

        verify(
          () => removeMonetaryRecord(
            monetaryRecord: cinema,
            recordDebtor: any(named: 'recordDebtor'),
          ),
        ).called(1);
        expect(find.text('Anotação excluída'), findsOneWidget);
        expect(find.byType(DebtorPage), findsOneWidget);
        expect(find.text('Cinema'), findsNothing);
        expect(find.text('Nada anotado com Ana'), findsOneWidget);
      },
    );

    testWidgets('cancelling the removal keeps the record', (tester) async {
      shrinkText(tester);
      storedRecords = [debt('Cinema', thisMonth)];
      await openAnasPage(tester);

      await tester.longPress(find.text('Cinema'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      verifyNever(
        () => removeMonetaryRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      );
      expect(find.text('Cinema'), findsOneWidget);
    });

    testWidgets('scrolled to the end, the last row clears "Anotar"', (
      tester,
    ) async {
      storedRecords = [
        for (var i = 1; i <= 12; i++) debt('Compra $i', thisMonth),
      ];
      await openAnasPage(tester);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -3000));
      await tester.pumpAndSettle();

      // The rows go newest added first, so "Compra 1" is last.
      final lastRow = tester.getRect(find.text('Compra 1'));
      final fab = tester.getRect(find.byType(NewRecordFab));
      expect(lastRow.bottom, lessThan(fab.top));
    });
  });

  group('Anotar', () {
    testWidgets('opens the first step on "Me deve", with Ana chosen', (
      tester,
    ) async {
      await openAnasPage(tester);

      await tester.tap(find.text('Anotar'));
      await tester.pumpAndSettle();

      expect(find.byType(RecordValueStepPage), findsOneWidget);
      expect(find.text('Nova anotação'), findsOneWidget);
      expect(find.text('Quem te deve?'), findsOneWidget);
      final step = tester.element(find.byType(RecordValueStepPage));
      final state = BlocProvider.of<RecordValueStepBloc>(step).state;
      expect(state.kind, RecordKind.theyOweMe);
      expect(state.selectedDebtor, storedDebtor);
    });
  });
}
