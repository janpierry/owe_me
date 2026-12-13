import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/use_cases/debtor/edit_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/debtor/remove_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/add_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/edit_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_last_payment_method.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/add_recurring_owe_record.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/presentation/pages/recurring_records/recurring_records_page.dart';
import 'package:owe_me/src/presentation/blocs/recurring_records/recurring_records_bloc.dart';
import 'package:owe_me/src/presentation/notifiers/generated_records_notifier.dart';
import 'package:owe_me/src/presentation/blocs/debtor/debtor_bloc.dart';
import 'package:owe_me/src/presentation/blocs/edit_person/edit_person_bloc.dart';
import 'package:owe_me/src/presentation/blocs/home_debtors/home_debtors_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/value_step/record_value_step_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/description_step/record_description_step_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/review_step/record_review_step_bloc.dart';
import 'package:owe_me/src/presentation/containers/home_container.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/enums/record_date_option.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_description_step_setup.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_review_step_setup.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/navigation/app_route_observer.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_review_step_page.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_date_chips.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_payment_method_buttons.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_review_value_row.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/add_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_credits.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_debts.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/remove_favorite_description.dart';
import 'package:owe_me/src/presentation/pages/debtor_page.dart';
import 'package:owe_me/src/presentation/pages/home_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_value_step_page.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_amount_field.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_type_buttons.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/history/history_month.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/person_balance_card.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/remove_debtor_monetary_record_confirmation_dialog.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/delete_person_dialog.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/edit_person_sheet.dart';
import 'package:owe_me/src/presentation/widgets/shared/new_record_fab.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/source_recurrence_note.dart';

class MockAddRecurringOweRecord extends Mock implements AddRecurringOweRecord {}

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockAddDebtor extends Mock implements AddDebtor {}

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

class MockLoadDebtorFavoriteDebts extends Mock
    implements LoadDebtorFavoriteDebts {}

class MockLoadDebtorFavoriteCredits extends Mock
    implements LoadDebtorFavoriteCredits {}

class MockAddFavoriteDescription extends Mock
    implements AddFavoriteDescription {}

class MockLoadLastPaymentMethod extends Mock implements LoadLastPaymentMethod {}

class MockRemoveFavoriteDescription extends Mock
    implements RemoveFavoriteDescription {}

void main() {
  late MockAddRecurringOweRecord addRecurrence;
  final getIt = GetIt.instance;
  late GeneratedRecordsNotifier generatedRecords;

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
  late MockAddMonetaryRecordAndUpdateDebtor addMonetaryRecord;
  late MockEditMonetaryRecordAndUpdateDebtor editMonetaryRecord;
  late MockRemoveMonetaryRecordAndUpdateDebtor removeMonetaryRecord;
  // Stands in for the debtor's recurrences in the database.
  late List<RecurringOweRecord> storedRecurrences;
  late MockLoadDebtorRecurringOweRecords loadRecurrences;

  setUpAll(() {
    registerFallbackValue(Debtor.create(nickname: 'Fallback').asRight());
    registerFallbackValue(pixPayment);
  });

  setUp(() {
    addRecurrence = MockAddRecurringOweRecord();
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

    storedRecurrences = [];
    loadRecurrences = MockLoadDebtorRecurringOweRecords();
    when(() => loadRecurrences(any()))
        .thenAnswer((_) async => Right(storedRecurrences));

    final loadHistory = MockLoadDebtorMonetaryRecordHistory();
    when(() => loadHistory(any()))
        .thenAnswer((_) async => Right(storedRecords));

    // Saving a record moves the stored balance, as the use cases do.
    addMonetaryRecord = MockAddMonetaryRecordAndUpdateDebtor();
    when(
      () => addMonetaryRecord(
        monetaryRecord: any(named: 'monetaryRecord'),
        recordDebtor: any(named: 'recordDebtor'),
      ),
    ).thenAnswer((invocation) async {
      final record =
          invocation.namedArguments[#monetaryRecord] as MonetaryRecord;
      storedDebtor = storedDebtor.withMonetaryRecordAdded(record).asRight();
      return Right((record: record.withId(41), debtor: storedDebtor));
    });

    editMonetaryRecord = MockEditMonetaryRecordAndUpdateDebtor();
    when(
      () => editMonetaryRecord(
        newMonetaryRecord: any(named: 'newMonetaryRecord'),
        oldMonetaryRecord: any(named: 'oldMonetaryRecord'),
        recordDebtor: any(named: 'recordDebtor'),
      ),
    ).thenAnswer((invocation) async {
      storedDebtor = storedDebtor
          .withMonetaryRecordEdited(
            newRecord:
                invocation.namedArguments[#newMonetaryRecord] as MonetaryRecord,
            oldRecord:
                invocation.namedArguments[#oldMonetaryRecord] as MonetaryRecord,
          )
          .asRight();
      return Right(storedDebtor);
    });

    final loadFavoriteDebts = MockLoadDebtorFavoriteDebts();
    when(() => loadFavoriteDebts(any()))
        .thenAnswer((_) async => const Right([]));

    final loadLastPaymentMethod = MockLoadLastPaymentMethod();
    when(() => loadLastPaymentMethod())
        .thenAnswer((_) async => const Right(PaymentMethod.cash));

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

    generatedRecords = GeneratedRecordsNotifier();
    getIt
      ..registerSingleton<GeneratedRecordsNotifier>(generatedRecords)
      ..registerFactoryParam<RecurringRecordsBloc, Debtor, void>(
        (debtor, _) => RecurringRecordsBloc(
          debtor: debtor,
          loadDebtorRecurringOweRecords: loadRecurrences,
        ),
      )
      ..registerFactory<HomeDebtorsBloc>(
        () => HomeDebtorsBloc(loadDebtors: loadDebtors),
      )
      ..registerFactory<DebtorBloc>(
        () => DebtorBloc(
          loadDebtors: loadDebtors,
          loadDebtorMonetaryRecordHistory: loadHistory,
          loadDebtorRecurringOweRecords: loadRecurrences,
          removeMonetaryRecordAndUpdateDebtor: removeMonetaryRecord,
        ),
      )
      ..registerFactoryParam<RecordValueStepBloc, RecordValueStepSetup, void>(
        (setup, _) => RecordValueStepBloc(
          setup: setup,
          loadDebtors: loadDebtors,
          addDebtor: MockAddDebtor(),
        ),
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
      ..registerFactoryParam<
        RecordDescriptionStepBloc,
        RecordDescriptionStepSetup,
        void
      >(
        (setup, _) => RecordDescriptionStepBloc(
          setup: setup,
          loadDebtorFavoriteDebts: loadFavoriteDebts,
          loadDebtorFavoriteCredits: MockLoadDebtorFavoriteCredits(),
          addFavoriteDescription: MockAddFavoriteDescription(),
          removeFavoriteDescription: MockRemoveFavoriteDescription(),
        ),
      )
      ..registerFactoryParam<RecordReviewStepBloc, RecordReviewStepSetup, void>(
        (setup, _) => RecordReviewStepBloc(
          setup: setup,
          addMonetaryRecordAndUpdateDebtor: addMonetaryRecord,
          editMonetaryRecordAndUpdateDebtor: editMonetaryRecord,
          loadDebtorFavoriteDebts: loadFavoriteDebts,
          loadDebtorFavoriteCredits: MockLoadDebtorFavoriteCredits(),
          addFavoriteDescription: MockAddFavoriteDescription(),
          removeFavoriteDescription: MockRemoveFavoriteDescription(),
          loadLastPaymentMethod: loadLastPaymentMethod,
          addRecurringOweRecord: addRecurrence,
        ),
      );
  });

  tearDown(() => getIt.reset());

  /// Starts the app on Home and opens Ana's page, the way the user gets there.
  Future<void> openAnasPage(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        home: const HomeContainer(),
        // As in the app: Home reloads when the user comes back to it.
        navigatorObservers: [appRouteObserver],
      ),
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

  String currency(int cents) =>
      MoneyFormatter.toStringCurrency(Money(cents: cents));

  /// The amount on Ana's balance card.
  Finder balance(int cents) => find.descendant(
    of: find.byType(PersonBalanceCard),
    matching: find.text(currency(cents), findRichText: true),
  );

  /// Ana's balance on her Home row.
  Finder homeBalance(int cents) =>
      find.text(currency(cents), findRichText: true);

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
        expect(find.text('Pessoa salva'), findsOneWidget);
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
        expect(find.text('Pessoa excluída'), findsOneWidget);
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
    setUp(() {
      storedRecords = [lunchDebt];
      // R\$ 25,00 of lunch and R\$ 10,00 before it.
      storedDebtor = storedDebtor
          .copyWith(totalDebt: const Money(cents: 3500))
          .asRight();
    });

    testWidgets(
      'tapping the row opens it on the review to edit, and "Ontem" saves the '
      'record with only the date changed, back on the page',
      (tester) async {
        await openAnasPage(tester);

        await openRecord(tester, 'Almoço');

        expect(find.byType(RecordReviewStepPage), findsOneWidget);
        expect(find.text('Editar anotação'), findsOneWidget);
        expect(find.text('Salvar'), findsOneWidget);
        final valueRow = find.byType(RecordReviewValueRow);
        expect(
          find.descendant(of: valueRow, matching: find.text('Me deve')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: valueRow,
            matching: find.text(currency(2500), findRichText: true),
          ),
          findsOneWidget,
        );
        expect(
          tester.widget<RecordDateChips>(find.byType(RecordDateChips)).selected,
          RecordDateOption.other,
        );

        await tester.tap(find.text('Ontem'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Salvar'));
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
        final yesterday = RecordDateOption.dayBefore(
          RecordDateOption.dayOf(DateTime.now()),
        );
        expect(savedRecord, lunchDebt.copyWith(date: yesterday).asRight());

        expect(find.byType(RecordReviewStepPage), findsNothing);
        expect(find.byType(DebtorPage), findsOneWidget);
        expect(
          find.text('Anotação salva: Almoço, ${currency(2500)}'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'the person row opens the first step with Ana fixed, the new amount '
      'comes back to the review, and saving updates the page and Home',
      (tester) async {
        await openAnasPage(tester);
        await openRecord(tester, 'Almoço');

        await tester.tap(find.byType(RecordReviewValueRow));
        await tester.pumpAndSettle();

        expect(find.text('Editar anotação'), findsOneWidget);
        expect(find.text('Quem te deve?'), findsOneWidget);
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

        expect(find.byType(RecordReviewStepPage), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(RecordReviewValueRow),
            matching: find.text(currency(3200), findRichText: true),
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Salvar'));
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

        // R\$ 35,00 − R\$ 25,00 + R\$ 32,00.
        expect(find.byType(DebtorPage), findsOneWidget);
        expect(balance(4200), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);
        expect(homeBalance(4200), findsWidgets);
      },
    );

    testWidgets(
      'going back from the review without saving returns to the person page '
      'and saves nothing',
      (tester) async {
        await openAnasPage(tester);
        await openRecord(tester, 'Almoço');
        await tester.tap(find.text('Ontem'));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Voltar'));
        await tester.pumpAndSettle();

        expect(find.byType(DebtorPage), findsOneWidget);
        expect(balance(3500), findsOneWidget);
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
      'tapping the row opens step 3 in edit mode, with its method and date; '
      'the amount changes in step 1, the method on the review, and "Salvar" '
      'saves them back on the page',
      (tester) async {
        await openAnasPage(tester);

        await openRecord(tester, 'Me pagou');

        expect(find.byType(RecordReviewStepPage), findsOneWidget);
        expect(find.text('Editar anotação'), findsOneWidget);
        expect(find.text('Salvar'), findsOneWidget);
        final valueRow = find.byType(RecordReviewValueRow);
        expect(
          find.descendant(of: valueRow, matching: find.text('Me pagou')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: valueRow,
            matching: find.text(currency(1000), findRichText: true),
          ),
          findsOneWidget,
        );
        expect(
          tester
              .widget<RecordPaymentMethodButtons>(
                find.byType(RecordPaymentMethodButtons),
              )
              .selected,
          PaymentMethod.pix,
        );
        expect(
          tester.widget<RecordDateChips>(find.byType(RecordDateChips)).selected,
          RecordDateOption.other,
        );

        await tester.tap(valueRow);
        await tester.pumpAndSettle();

        expect(find.text('Editar anotação'), findsOneWidget);
        expect(find.text('Quem te pagou?'), findsOneWidget);
        expect(find.text('Nova pessoa'), findsNothing);
        // A saved payment can't become a debt (§7.3).
        expect(
          tester
              .widget<RecordTypeButtons>(find.byType(RecordTypeButtons))
              .enabled,
          {RecordKind.theyPaidMe},
        );
        await tester.enterText(
          find.descendant(
            of: find.byType(RecordAmountField),
            matching: find.byType(TextField),
          ),
          '5000',
        );
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        expect(find.byType(RecordReviewStepPage), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(RecordReviewValueRow),
            matching: find.text(currency(5000), findRichText: true),
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Dinheiro'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Salvar'));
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
            paymentMethod: PaymentMethod.cash,
          ),
        );

        // R\$ 10,00 + R\$ 10,00 − R\$ 50,00: you now owe Ana R\$ 30,00.
        expect(find.byType(RecordReviewStepPage), findsNothing);
        expect(find.byType(DebtorPage), findsOneWidget);
        expect(
          find.text('Anotação salva: pagamento de ${currency(5000)}'),
          findsOneWidget,
        );
        expect(storedDebtor.totalDebt, const Money(cents: -3000));
        expect(find.text('Você deve para Ana'), findsOneWidget);
        expect(balance(3000), findsOneWidget);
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
        await tester.tap(find.text('Dinheiro'));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Voltar'));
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

  group('After recurring records were created on start or resume', () {
    testWidgets('the page reads Ana again and shows her new balance and '
        'history', (tester) async {
      await openAnasPage(tester);
      expect(balance(1000), findsOneWidget);

      // The Streaming of the month was created in the background.
      final streaming = OweRecord.create(
        id: 9,
        amount: RecordAmount.create(const Money(cents: 1500)).asRight(),
        description: 'Streaming',
        // This month's, so it shows open in the history.
        date: DateTime.now(),
        oweType: OweType.debt,
      ).asRight();
      storedRecords = [streaming];
      storedDebtor = storedDebtor.withMonetaryRecordAdded(streaming).asRight();
      generatedRecords.notify(1);
      await tester.pumpAndSettle();

      expect(balance(2500), findsOneWidget);
      expect(find.text('Streaming'), findsOneWidget);
    });

    testWidgets('a record saved after that adds to the new balance, not to '
        'the one loaded before', (tester) async {
      await openAnasPage(tester);
      storedDebtor = storedDebtor
          .copyWith(totalDebt: const Money(cents: 2500))
          .asRight();
      generatedRecords.notify(1);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(RecordAmountField), '500');
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Anotar'));
      await tester.pumpAndSettle();

      expect(balance(3000), findsOneWidget);
    });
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
        expect(find.text('Excluir esta anotação?'), findsOneWidget);
        expect(
          find.text(
            'Ela sai do histórico e o saldo é recalculado. Não dá para '
            'desfazer.',
          ),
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

    testWidgets('a removal that fails says so in Portuguese', (tester) async {
      shrinkText(tester);
      storedRecords = [debt('Cinema', thisMonth)];
      when(
        () => removeMonetaryRecord(
          monetaryRecord: any(named: 'monetaryRecord'),
          recordDebtor: any(named: 'recordDebtor'),
        ),
      ).thenAnswer((_) async => const Left(DefaultFailure()));
      await openAnasPage(tester);

      await tester.longPress(find.text('Cinema'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      expect(
        find.text('Não foi possível excluir a anotação. Tente de novo.'),
        findsOneWidget,
      );
      expect(find.textContaining('Unexpected'), findsNothing);
      expect(find.text('Cinema'), findsOneWidget);
    });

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

    testWidgets(
      'saving comes back to Ana\'s page with the confirmation and her new '
      'balance, and Home shows it too',
      (tester) async {
        await openAnasPage(tester);
        await tester.tap(find.text('Anotar'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.descendant(
            of: find.byType(RecordAmountField),
            matching: find.byType(TextField),
          ),
          '3200',
        );
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Anotar'));
        await tester.pumpAndSettle();

        expect(find.byType(RecordReviewStepPage), findsNothing);
        expect(find.byType(DebtorPage), findsOneWidget);
        expect(
          find.text('Anotado: ${currency(3200)} para Ana'),
          findsOneWidget,
        );
        // R\$ 10,00 + R\$ 32,00.
        expect(balance(4200), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);
        expect(homeBalance(4200), findsWidgets);
      },
    );
  });

  // Last in the file: it loads Inter, which then stays loaded, so the tests
  // above keep the test font, whose glyphs are all 1em wide.
  group('at 1.3× text, in Inter', () {
    // As long as a nickname and a description can be (`NicknameRules` and
    // `DescriptionRules`).
    const longNickname = 'Maria Aparecida dos Santos Albuquerque de Oliveira';
    final longDescription = 'Presente de aniversário ' * 4;
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, 1);

    setUpAll(() async {
      final inter = FontLoader('Inter')
        ..addFont(rootBundle.load('assets/fonts/Inter[opsz,wght].ttf'));
      await inter.load();
    });

    /// Opens the page of [storedDebtor] from Home on a phone-sized screen,
    /// at 1.3× text.
    Future<void> openPage(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        MaterialApp(
          theme: OweMeTheme.light,
          home: const HomeContainer(),
          navigatorObservers: [appRouteObserver],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(storedDebtor.nickname));
      await tester.pumpAndSettle();
      expect(find.byType(DebtorPage), findsOneWidget);
    }

    for (final (standing, cents) in [
      ('owes you', Money.max.cents),
      ('you owe', -Money.max.cents),
    ]) {
      testWidgets(
        'fits a long nickname, a long description and the largest amounts, '
        'when $standing',
        (tester) async {
          storedDebtor = Debtor.create(
            id: 1,
            nickname: longNickname,
            totalDebt: Money(cents: cents),
          ).asRight();
          storedRecords = [
            OweRecord.create(
              id: 1,
              amount: RecordAmount.create(Money.max).asRight(),
              description: longDescription.trim(),
              date: day,
              oweType: OweType.debt,
            ).asRight(),
            PaymentRecord(
              id: 2,
              amount: RecordAmount.create(Money.max).asRight(),
              date: day,
              paymentMethod: PaymentMethod.pix,
            ),
          ];

          await openPage(tester);

          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('fits a long nickname when settled, with no history', (
      tester,
    ) async {
      storedDebtor = Debtor.create(id: 1, nickname: longNickname).asRight();

      await openPage(tester);

      expect(tester.takeException(), isNull);
    });
  });

  group('"Repetições" (Pessoa, PessoaRepeticoes)', () {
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

    Finder recurrencesButton() => find.widgetWithText(TextButton, 'Repetições');

    testWidgets('a person with no recurrence has no "Repetições"', (
      tester,
    ) async {
      storedRecords = [lunchDebt];

      await openAnasPage(tester);

      expect(find.text('Histórico'), findsOneWidget);
      expect(recurrencesButton(), findsNothing);
    });

    testWidgets('with one, ↻ "Repetições" sits next to "Histórico"', (
      tester,
    ) async {
      storedRecords = [lunchDebt];
      storedRecurrences = [streaming];

      await openAnasPage(tester);

      expect(recurrencesButton(), findsOneWidget);
      expect(
        find.descendant(
          of: recurrencesButton(),
          matching: find.byIcon(Icons.repeat),
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows even before the first record of the history', (
      tester,
    ) async {
      storedRecurrences = [streaming.end(DateTime(2026, 11, 1)).asRight()];

      await openAnasPage(tester);

      expect(recurrencesButton(), findsOneWidget);
    });

    testWidgets('opens the person\'s "Repetições", and the history reloads '
        'on the way back', (tester) async {
      storedRecords = [lunchDebt];
      storedRecurrences = [streaming];
      await openAnasPage(tester);
      clearInteractions(loadRecurrences);

      await tester.tap(recurrencesButton());
      await tester.pumpAndSettle();

      expect(find.byType(RecurringRecordsPage), findsOneWidget);
      expect(find.text('Ativa · 1'), findsOneWidget);
      verify(() => loadRecurrences(any())).called(1);

      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();

      expect(find.byType(RecurringRecordsPage), findsNothing);
      verify(() => loadRecurrences(any())).called(1);
    });
  });

  group('editing a record a recurrence created (EditarOcorrencia)', () {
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

    testWidgets('the review says where the record came from', (tester) async {
      final now = DateTime.now();
      storedRecords = [
        OweRecord.create(
          id: 9,
          amount: RecordAmount.create(const Money(cents: 1500)).asRight(),
          description: 'Streaming',
          date: DateTime(now.year, now.month, now.day),
          oweType: OweType.debt,
          recurrenceId: 3,
          recurrencePeriod: YearMonth(now.year, now.month),
        ).asRight(),
      ];
      storedRecurrences = [streaming];
      await openAnasPage(tester);

      await openRecord(tester, 'Streaming');

      expect(find.byType(RecordReviewStepPage), findsOneWidget);
      expect(find.byType(SourceRecurrenceNote), findsOneWidget);
      expect(
        find.textContaining('veio da repetição', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('a record of no recurrence opens with no note', (tester) async {
      storedRecords = [lunchDebt];
      storedRecurrences = [streaming];
      await openAnasPage(tester);

      await openRecord(tester, 'Almoço');

      expect(find.byType(RecordReviewStepPage), findsOneWidget);
      expect(find.byType(SourceRecurrenceNote), findsNothing);
    });
  });
}
