import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';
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
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_flow_result.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_review_step_setup.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/review_step/record_review_value_row.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/description_step/record_description_step_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/value_step/record_value_step_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/review_step/record_review_step_bloc.dart';
import 'package:owe_me/src/presentation/containers/record_flow/record_description_step_container.dart';
import 'package:owe_me/src/presentation/containers/record_flow/record_review_step_container.dart';
import 'package:owe_me/src/presentation/containers/record_flow/record_value_step_container.dart';
import 'package:owe_me/src/presentation/models/drafts/record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_description_step_setup.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/navigation/record_flow.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_description_step_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_value_step_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_review_step_page.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/description_step/record_description_field.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_flow_footer.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_amount_field.dart';

class MockAddRecurringOweRecord extends Mock implements AddRecurringOweRecord {}

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockAddDebtor extends Mock implements AddDebtor {}

class MockAddFavoriteDescription extends Mock
    implements AddFavoriteDescription {}

class MockLoadDebtorFavoriteDebts extends Mock
    implements LoadDebtorFavoriteDebts {}

class MockLoadDebtorFavoriteCredits extends Mock
    implements LoadDebtorFavoriteCredits {}

class MockRemoveFavoriteDescription extends Mock
    implements RemoveFavoriteDescription {}

class MockAddMonetaryRecordAndUpdateDebtor extends Mock
    implements AddMonetaryRecordAndUpdateDebtor {}

class MockEditMonetaryRecordAndUpdateDebtor extends Mock
    implements EditMonetaryRecordAndUpdateDebtor {}

class MockLoadLastPaymentMethod extends Mock implements LoadLastPaymentMethod {}

class MockRemoveMonetaryRecordAndUpdateDebtor extends Mock
    implements RemoveMonetaryRecordAndUpdateDebtor {}

class FakeDebtor extends Fake implements Debtor {}

void main() {
  late MockAddRecurringOweRecord addRecurrence;
  final getIt = GetIt.instance;
  final ana = Debtor.create(id: 1, nickname: 'Ana').asRight();
  final bia = Debtor.create(id: 2, nickname: 'Bia').asRight();

  // A saved debt of Ana's, as her page opens it to edit.
  final lunch = OweRecord.create(
    id: 7,
    amount: RecordAmount.create(const Money(cents: 4500)).asRight(),
    description: 'Cinema',
    date: DateTime(2026, 12, 2),
    oweType: OweType.debt,
  ).asRight();

  late MockAddMonetaryRecordAndUpdateDebtor addRecord;
  late MockEditMonetaryRecordAndUpdateDebtor editRecord;
  late MockRemoveMonetaryRecordAndUpdateDebtor removeRecord;
  late MockLoadDebtorFavoriteDebts loadFavoriteDebts;

  /// What the flow completed with, once it closed.
  late List<RecordFlowResult?> results;

  setUpAll(() {
    registerFallbackValue(FakeDebtor());
    registerFallbackValue(lunch);
  });

  setUp(() {
    addRecurrence = MockAddRecurringOweRecord();
    results = [];
    addRecord = MockAddMonetaryRecordAndUpdateDebtor();
    when(
      () => addRecord(
        monetaryRecord: any(named: 'monetaryRecord'),
        recordDebtor: any(named: 'recordDebtor'),
      ),
    ).thenAnswer((invocation) async {
      final record =
          invocation.namedArguments[#monetaryRecord] as MonetaryRecord;
      return Right((
        record: record.withId(41),
        debtor: (invocation.namedArguments[#recordDebtor] as Debtor)
            .withMonetaryRecordAdded(record)
            .asRight(),
      ));
    });
    editRecord = MockEditMonetaryRecordAndUpdateDebtor();
    when(
      () => editRecord(
        newMonetaryRecord: any(named: 'newMonetaryRecord'),
        oldMonetaryRecord: any(named: 'oldMonetaryRecord'),
        recordDebtor: any(named: 'recordDebtor'),
      ),
    ).thenAnswer(
      (invocation) async =>
          Right(invocation.namedArguments[#recordDebtor] as Debtor),
    );

    removeRecord = MockRemoveMonetaryRecordAndUpdateDebtor();
    when(
      () => removeRecord(
        monetaryRecord: any(named: 'monetaryRecord'),
        recordDebtor: any(named: 'recordDebtor'),
      ),
    ).thenAnswer(
      (invocation) async => Right(
        (invocation.namedArguments[#recordDebtor] as Debtor)
            .withMonetaryRecordRemoved(
              invocation.namedArguments[#monetaryRecord] as MonetaryRecord,
            )
            .asRight(),
      ),
    );

    final loadDebtors = MockLoadDebtors();
    when(() => loadDebtors()).thenAnswer((_) async => Right([ana, bia]));
    loadFavoriteDebts = MockLoadDebtorFavoriteDebts();
    when(() => loadFavoriteDebts(any()))
        .thenAnswer((_) async => const Right([]));
    final loadLastPaymentMethod = MockLoadLastPaymentMethod();
    when(() => loadLastPaymentMethod())
        .thenAnswer((_) async => const Right(PaymentMethod.pix));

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
          loadDebtorFavoriteCredits: MockLoadDebtorFavoriteCredits(),
          addFavoriteDescription: MockAddFavoriteDescription(),
          removeFavoriteDescription: MockRemoveFavoriteDescription(),
        ),
      )
      ..registerFactoryParam<RecordReviewStepBloc, RecordReviewStepSetup, void>(
        (setup, _) => RecordReviewStepBloc(
          setup: setup,
          addMonetaryRecordAndUpdateDebtor: addRecord,
          editMonetaryRecordAndUpdateDebtor: editRecord,
          removeMonetaryRecordAndUpdateDebtor: removeRecord,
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

  /// Pumps a page with a single button that runs [open], the way an entry
  /// point does, and taps it.
  Future<void> openFrom(
    WidgetTester tester,
    Future<Object?> Function(BuildContext context) open,
  ) async {
    // The test font draws every glyph 1em wide; the older pages after the
    // first step overflow a phone-sized screen with it.
    tester.platformDispatcher.textScaleFactorTestValue = 0.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  final result = await open(context);
                  if (result is RecordFlowResult?) results.add(result);
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  Future<void> typeAmount(WidgetTester tester, String digits) =>
      tester.enterText(
        find.descendant(
          of: find.byType(RecordAmountField),
          matching: find.byType(TextField),
        ),
        digits,
      );

  Future<void> typeDescription(WidgetTester tester, String text) =>
      tester.enterText(
        find.descendant(
          of: find.byType(RecordDescriptionField),
          matching: find.byType(TextField),
        ),
        text,
      );

  Future<void> tapContinue(WidgetTester tester) async {
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
  }

  /// The review's main button: "Anotar", or "Salvar alterações" when
  /// editing.
  Future<void> tapSave(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(RecordFlowFooter),
        matching: find.byWidgetPredicate((widget) => widget is FilledButton),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('RecordFlow.start', () {
    testWidgets('opens the first step with the kind and person it was given', (
      tester,
    ) async {
      await openFrom(
        tester,
        (context) =>
            RecordFlow.start(context, debtor: bia, kind: RecordKind.iOweThem),
      );

      expect(find.byType(RecordValueStepPage), findsOneWidget);
      expect(find.text('Para quem você deve?'), findsOneWidget);
    });

    testWidgets('a debt goes on to the description step with its draft', (
      tester,
    ) async {
      await openFrom(
        tester,
        (context) => RecordFlow.start(context, debtor: ana),
      );

      await typeAmount(tester, '3200');
      await tapContinue(tester);

      final next = tester.widget<RecordDescriptionStepContainer>(
        find.byType(RecordDescriptionStepContainer),
      );
      expect(next.setup.debtor, ana);
      expect(next.setup.draft.oweType, OweType.debt);
      expect(next.setup.draft.amount, const Money(cents: 3200));
      expect(next.setup.draft.description, isNull);
      expect(next.setup.isEditingRecord, isFalse);
      expect(find.byType(RecordReviewStepPage), findsNothing);
    });

    testWidgets(
      'the description step goes on to the review with the description',
      (tester) async {
        await openFrom(
          tester,
          (context) => RecordFlow.start(context, debtor: ana),
        );
        await typeAmount(tester, '3200');
        await tapContinue(tester);

        await typeDescription(tester, 'Almoço');
        await tapContinue(tester);

        final next = tester.widget<RecordReviewStepContainer>(
          find.byType(RecordReviewStepContainer),
        );
        expect(next.setup.debtor, ana);
        final draft = next.setup.draft as OweRecordDraft;
        expect(draft.description, 'Almoço');
        expect(draft.amount, const Money(cents: 3200));
        expect(draft.oweType, OweType.debt);
        expect(next.setup.isEditingRecord, isFalse);
      },
    );

    testWidgets('from Home, the first step comes with the first person, whom '
        '"Continuar" takes on (#88)', (tester) async {
      await openFrom(tester, (context) => RecordFlow.start(context));

      await typeAmount(tester, '3200');
      await tapContinue(tester);

      final next = tester.widget<RecordDescriptionStepContainer>(
        find.byType(RecordDescriptionStepContainer),
      );
      expect(next.setup.debtor, ana);
    });

    testWidgets('a tapped favorite stays on the description step, and '
        '"Continuar" takes it, with what was typed after it, to the review '
        '(#88)', (tester) async {
      final almoco = FavoriteDescription.create(
        id: 1,
        description: 'Almoço',
        favoriteType: OweType.debt,
      ).asRight();
      when(() => loadFavoriteDebts(any()))
          .thenAnswer((_) async => Right([almoco]));
      await openFrom(
        tester,
        (context) => RecordFlow.start(context, debtor: ana),
      );
      await typeAmount(tester, '3200');
      await tapContinue(tester);

      await tester.tap(find.text('Almoço'));
      await tester.pumpAndSettle();

      expect(find.byType(RecordDescriptionStepPage), findsOneWidget);
      expect(find.byType(RecordReviewStepPage), findsNothing);

      await typeDescription(tester, 'Almoço com a Ana');
      await tapContinue(tester);

      final next = tester.widget<RecordReviewStepContainer>(
        find.byType(RecordReviewStepContainer),
      );
      final draft = next.setup.draft as OweRecordDraft;
      expect(draft.description, 'Almoço com a Ana');
    });

    testWidgets(
      '"Me pagou" skips the description: "Continuar" goes straight to the '
      'review, with the person and amount',
      (tester) async {
        await openFrom(
          tester,
          (context) => RecordFlow.start(
            context,
            debtor: ana,
            kind: RecordKind.theyPaidMe,
          ),
        );

        await typeAmount(tester, '3200');
        await tapContinue(tester);

        expect(find.byType(RecordDescriptionStepPage), findsNothing);
        final next = tester.widget<RecordReviewStepContainer>(
          find.byType(RecordReviewStepContainer),
        );
        expect(next.setup.debtor, ana);
        expect(next.setup.kind, RecordKind.theyPaidMe);
        expect(next.setup.draft.amount, const Money(cents: 3200));
        expect(next.setup.isEditingRecord, isFalse);

        // Back returns to the first step.
        await tester.tap(find.byTooltip('Voltar'));
        await tester.pumpAndSettle();
        expect(find.byType(RecordValueStepPage), findsOneWidget);
      },
    );

    testWidgets('the close button leaves the flow, with nothing saved', (
      tester,
    ) async {
      await openFrom(tester, (context) => RecordFlow.start(context));

      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();

      expect(find.byType(RecordValueStepPage), findsNothing);
      expect(find.text('Abrir'), findsOneWidget);
      expect(results, [null]);
    });
  });

  group('saving from the review', () {
    String currency(int cents) =>
        MoneyFormatter.toStringCurrency(Money(cents: cents));

    /// Goes through the three steps for Ana: R\$ 32,00 and [description].
    Future<void> fillSteps(WidgetTester tester, {String? description}) async {
      await typeAmount(tester, '3200');
      await tapContinue(tester);
      if (description != null) await typeDescription(tester, description);
      await tapContinue(tester);
    }

    testWidgets(
      '"Anotar" closes every step, back to where the flow started, and hands '
      'back what was saved, with its id and confirmation (HomeConfirmado)',
      (tester) async {
        await openFrom(
          tester,
          (context) => RecordFlow.start(context, debtor: ana),
        );
        await fillSteps(tester, description: 'Almoço');
        expect(find.byType(RecordReviewStepPage), findsOneWidget);

        await tester.tap(find.text('Anotar'));
        await tester.pumpAndSettle();

        expect(find.text('Abrir'), findsOneWidget);
        expect(find.byType(RecordReviewStepPage), findsNothing);
        expect(find.byType(RecordDescriptionStepPage), findsNothing);
        expect(find.byType(RecordValueStepPage), findsNothing);
        final result = results.single!;
        expect(result, isA<RecordAdded>());
        expect(
          result.confirmation,
          'Anotado: Almoço, ${currency(3200)} para Ana',
        );
        expect(result.debtor.totalDebt, const Money(cents: 3200));
        final record = result.record as OweRecord;
        expect(record.id, 41);
        expect(record.description, 'Almoço');
        expect(record.amount.value, const Money(cents: 3200));
        // The screen that opened the flow confirms it, with "Desfazer".
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets('without a description, the confirmation leaves it out', (
      tester,
    ) async {
      await openFrom(
        tester,
        (context) => RecordFlow.start(context, debtor: ana),
      );
      await fillSteps(tester);

      await tester.tap(find.text('Anotar'));
      await tester.pumpAndSettle();

      expect(
        results.single!.confirmation,
        'Anotado: ${currency(3200)} para Ana',
      );
    });

    testWidgets(
      'after the review sent the user back to the first step, saving still '
      'closes the whole flow',
      (tester) async {
        await openFrom(
          tester,
          (context) => RecordFlow.start(context, debtor: ana),
        );
        await fillSteps(tester, description: 'Almoço');

        await tester.tap(find.byType(RecordReviewValueRow));
        await tester.pumpAndSettle();
        await typeAmount(tester, '5000');
        await tapContinue(tester);
        await tester.tap(find.text('Anotar'));
        await tester.pumpAndSettle();

        expect(find.text('Abrir'), findsOneWidget);
        expect(
          results.single!.confirmation,
          'Anotado: Almoço, ${currency(5000)} para Ana',
        );
        expect(results.single!.debtor.totalDebt, const Money(cents: 5000));
      },
    );

    testWidgets('back from the review returns to the description step', (
      tester,
    ) async {
      await openFrom(
        tester,
        (context) => RecordFlow.start(context, debtor: ana),
      );
      await fillSteps(tester, description: 'Almoço');

      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();

      expect(find.byType(RecordDescriptionStepPage), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets(
      'a payment: "Anotar" closes both steps and confirms who paid what',
      (tester) async {
        await openFrom(
          tester,
          (context) => RecordFlow.start(
            context,
            debtor: ana,
            kind: RecordKind.theyPaidMe,
          ),
        );
        await typeAmount(tester, '3200');
        await tapContinue(tester);

        await tester.tap(find.text('Anotar'));
        await tester.pumpAndSettle();

        expect(find.text('Abrir'), findsOneWidget);
        expect(find.byType(RecordReviewStepPage), findsNothing);
        expect(find.byType(RecordValueStepPage), findsNothing);
        final result = results.single!;
        expect(
          result.confirmation,
          'Anotado: pagamento de ${currency(3200)} de Ana',
        );
        final record = result.record as PaymentRecord;
        expect(record.amount.value, const Money(cents: 3200));
        // The last method used (#45).
        expect(record.paymentMethod, PaymentMethod.pix);
        expect(result.debtor.totalDebt, const Money(cents: -3200));
      },
    );
  });

  group('RecordFlow.editRecord', () {
    // A saved payment of Ana's, as her page opens it to edit.
    final payment = PaymentRecord(
      id: 8,
      amount: RecordAmount.create(const Money(cents: 9500)).asRight(),
      date: DateTime(2026, 12, 5),
      paymentMethod: PaymentMethod.cash,
    );

    testWidgets(
      'opens a debt on the review to edit it, and "Salvar alterações" '
      'returns with the edit',
      (tester) async {
        await openFrom(
          tester,
          (context) =>
              RecordFlow.editRecord(context, record: lunch, debtor: ana),
        );

        expect(find.text('Editar anotação'), findsOneWidget);
        final review = tester.widget<RecordReviewStepContainer>(
          find.byType(RecordReviewStepContainer),
        );
        expect(review.setup.recordToEdit, lunch);
        expect((review.setup.draft as OweRecordDraft).description, 'Cinema');

        await tapSave(tester);

        expect(find.text('Abrir'), findsOneWidget);
        expect(
          results.single!.confirmation,
          'Anotação salva: Cinema, '
          '${MoneyFormatter.toStringCurrency(const Money(cents: 4500))}',
        );
        expect(
          results.single,
          RecordEdited(record: lunch, previous: lunch, debtor: ana),
        );
        verify(
          () => editRecord(
            newMonetaryRecord: lunch,
            oldMonetaryRecord: lunch,
            recordDebtor: ana,
          ),
        ).called(1);
      },
    );

    testWidgets(
      '"Excluir" closes the edit and returns with the deleted record and the '
      'new balance (RegistroExcluido)',
      (tester) async {
        final anaWithCinema = ana
            .copyWith(totalDebt: const Money(cents: 9500))
            .asRight();
        await openFrom(
          tester,
          (context) => RecordFlow.editRecord(
            context,
            record: lunch,
            debtor: anaWithCinema,
          ),
        );

        await tester.tap(find.text('Excluir'));
        await tester.pumpAndSettle();

        expect(find.text('Abrir'), findsOneWidget);
        expect(find.byType(RecordReviewStepPage), findsNothing);
        final result = results.single!;
        expect(result, isA<RecordDeleted>());
        expect(result.record, lunch);
        expect(result.debtor.totalDebt, const Money(cents: 5000));
        expect(
          result.confirmation,
          'Anotação excluída: Cinema, '
          '${MoneyFormatter.toStringCurrency(const Money(cents: 4500))}',
        );
      },
    );

    testWidgets(
      'the description row opens the description step in edit mode, and the '
      'new description comes back to the same review',
      (tester) async {
        await openFrom(
          tester,
          (context) =>
              RecordFlow.editRecord(context, record: lunch, debtor: ana),
        );

        await tester.tap(find.text('Cinema'));
        await tester.pumpAndSettle();
        expect(find.byType(RecordDescriptionStepPage), findsOneWidget);
        expect(find.text('Editar anotação'), findsOneWidget);

        await typeDescription(tester, 'Teatro');
        await tapContinue(tester);

        expect(find.byType(RecordReviewStepPage), findsOneWidget);
        expect(find.text('Teatro'), findsOneWidget);

        // The review stayed where it was: back leaves it.
        await tester.tap(find.byTooltip('Voltar'));
        await tester.pumpAndSettle();
        expect(find.text('Abrir'), findsOneWidget);
        expect(results, [null]);
      },
    );

    testWidgets('opens a payment on its review, with its method, and "Salvar '
        'alterações" returns with the edit', (tester) async {
      await openFrom(
        tester,
        (context) =>
            RecordFlow.editRecord(context, record: payment, debtor: ana),
      );

      expect(find.text('Editar anotação'), findsOneWidget);
      expect(find.text('Como'), findsOneWidget);
      final review = tester.widget<RecordReviewStepContainer>(
        find.byType(RecordReviewStepContainer),
      );
      expect(review.setup.recordToEdit, payment);
      expect(
        (review.setup.draft as PaymentRecordDraft).paymentMethod,
        PaymentMethod.cash,
      );

      await tester.tap(find.text('Pix'));
      await tester.pumpAndSettle();
      await tapSave(tester);

      expect(find.text('Abrir'), findsOneWidget);
      expect(
        results.single!.confirmation,
        'Anotação salva: pagamento de '
        '${MoneyFormatter.toStringCurrency(const Money(cents: 9500))}',
      );
      verify(
        () => editRecord(
          newMonetaryRecord: payment.copyWith(paymentMethod: PaymentMethod.pix),
          oldMonetaryRecord: payment,
          recordDebtor: ana,
        ),
      ).called(1);
    });

    testWidgets(
      'a payment\'s value row opens the first step on "Me pagou", with the '
      'person fixed and the debts dimmed, and the new amount comes back to '
      'the same review',
      (tester) async {
        await openFrom(
          tester,
          (context) =>
              RecordFlow.editRecord(context, record: payment, debtor: ana),
        );

        await tester.tap(find.byType(RecordReviewValueRow));
        await tester.pumpAndSettle();
        expect(find.byType(RecordValueStepPage), findsOneWidget);
        expect(find.text('Quem te pagou?'), findsOneWidget);
        expect(find.text('Nova pessoa'), findsNothing);
        final setup = tester
            .widget<RecordValueStepContainer>(
              find.byType(RecordValueStepContainer),
            )
            .setup;
        expect(setup.mode, RecordValueStepMode.edit);
        expect(setup.recordToEdit, payment);

        await typeAmount(tester, '5000');
        await tapContinue(tester);

        expect(find.byType(RecordReviewStepPage), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(RecordReviewValueRow),
            matching: find.text(
              MoneyFormatter.toStringCurrency(const Money(cents: 5000)),
              findRichText: true,
            ),
          ),
          findsOneWidget,
        );

        // The review stayed where it was: back leaves it.
        await tester.tap(find.byTooltip('Voltar'));
        await tester.pumpAndSettle();
        expect(find.text('Abrir'), findsOneWidget);
      },
    );
  });

  testWidgets(
    'the review of a new payment sends its value row to the first step, on '
    '"Me pagou", and gets the new person and amount back',
    (tester) async {
      await openFrom(
        tester,
        (context) =>
            RecordFlow.start(context, debtor: ana, kind: RecordKind.theyPaidMe),
      );
      await typeAmount(tester, '3200');
      await tapContinue(tester);

      await tester.tap(find.byType(RecordReviewValueRow));
      await tester.pumpAndSettle();
      final setup = tester
          .widget<RecordValueStepContainer>(
            find.byType(RecordValueStepContainer).last,
          )
          .setup;
      expect(setup.mode, RecordValueStepMode.review);
      expect(setup.kind, RecordKind.theyPaidMe);

      await tester.tap(find.text('Bia').last);
      await typeAmount(tester, '5000');
      await tapContinue(tester);

      expect(find.byType(RecordReviewStepPage), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(RecordReviewValueRow),
          matching: find.text('Bia'),
        ),
        findsOneWidget,
      );
    },
  );
}
