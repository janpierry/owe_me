import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/add_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_credits.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_debts.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/remove_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/add_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/edit_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/description_step/record_description_step_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/value_step/record_value_step_bloc.dart';
import 'package:owe_me/src/presentation/blocs/set_owe_record/info_review/set_owe_record_info_review_bloc.dart';
import 'package:owe_me/src/presentation/blocs/set_payment_record/info_review/set_payment_record_info_review_bloc.dart';
import 'package:owe_me/src/presentation/containers/record_flow/record_description_step_container.dart';
import 'package:owe_me/src/presentation/containers/set_owe_record/set_owe_record_info_review_container.dart';
import 'package:owe_me/src/presentation/containers/set_payment_record/set_payment_record_form_container.dart';
import 'package:owe_me/src/presentation/containers/set_payment_record/set_payment_record_info_review_container.dart';
import 'package:owe_me/src/presentation/models/drafts/owe_record_draft.dart';
import 'package:owe_me/src/presentation/models/drafts/payment_record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_description_step_setup.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/navigation/record_flow.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_description_step_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_value_step_page.dart';
import 'package:owe_me/src/presentation/pages/set_owe_record/set_owe_record_date_step_page.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/description_step/record_description_field.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_amount_field.dart';
import 'package:owe_me/src/presentation/widgets/shared/owe_me_amount_text_form_field.dart';

class MockLoadDebtors extends Mock implements LoadDebtors {}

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

class FakeDebtor extends Fake implements Debtor {}

void main() {
  final getIt = GetIt.instance;
  final ana = Debtor.create(id: 1, nickname: 'Ana').asRight();
  final bia = Debtor.create(id: 2, nickname: 'Bia').asRight();

  setUpAll(() => registerFallbackValue(FakeDebtor()));

  setUp(() {
    final loadDebtors = MockLoadDebtors();
    when(() => loadDebtors()).thenAnswer((_) async => Right([ana, bia]));
    final loadFavoriteDebts = MockLoadDebtorFavoriteDebts();
    when(() => loadFavoriteDebts(any()))
        .thenAnswer((_) async => const Right([]));

    getIt
      ..registerFactoryParam<RecordValueStepBloc, RecordValueStepSetup, void>(
        (setup, _) =>
            RecordValueStepBloc(setup: setup, loadDebtors: loadDebtors),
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
      ..registerFactory<SetOweRecordInfoReviewBloc>(
        () => SetOweRecordInfoReviewBloc(
          addMonetaryRecordAndUpdateDebtor:
              MockAddMonetaryRecordAndUpdateDebtor(),
          editMonetaryRecordAndUpdateDebtor:
              MockEditMonetaryRecordAndUpdateDebtor(),
        ),
      )
      ..registerFactory<SetPaymentRecordInfoReviewBloc>(
        () => SetPaymentRecordInfoReviewBloc(
          addMonetaryRecordAndUpdateDebtor:
              MockAddMonetaryRecordAndUpdateDebtor(),
          editMonetaryRecordAndUpdateDebtor:
              MockEditMonetaryRecordAndUpdateDebtor(),
        ),
      );
  });

  tearDown(() => getIt.reset());

  /// Pumps a page with a single button that runs [open], the way an entry
  /// point does, and taps it.
  Future<void> openFrom(
    WidgetTester tester,
    void Function(BuildContext context) open,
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
                onPressed: () => open(context),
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
    });

    testWidgets(
      'the description step goes on to the date step with the description',
      (tester) async {
        await openFrom(
          tester,
          (context) =>
              RecordFlow.start(context, debtor: ana, fromDebtorPage: true),
        );
        await typeAmount(tester, '3200');
        await tapContinue(tester);

        await typeDescription(tester, 'Almoço');
        await tapContinue(tester);

        final next = tester.widget<SetOweRecordDateStepPage>(
          find.byType(SetOweRecordDateStepPage),
        );
        expect(next.recordDebtor, ana);
        expect(next.oweRecordDraft.description, 'Almoço');
        expect(next.oweRecordDraft.amount, const Money(cents: 3200));
        expect(next.oweRecordToEdit, isNull);
        expect(next.isReviewing, isFalse);
        expect(next.fromDebtorPage, isTrue);
      },
    );

    testWidgets(
      '"Me pagou" goes on to the payment form with the person and amount '
      'filled in',
      (tester) async {
        await openFrom(
          tester,
          (context) => RecordFlow.start(
            context,
            debtor: ana,
            kind: RecordKind.theyPaidMe,
            fromDebtorPage: true,
          ),
        );

        await typeAmount(tester, '3200');
        await tapContinue(tester);

        final next = tester.widget<SetPaymentRecordFormContainer>(
          find.byType(SetPaymentRecordFormContainer),
        );
        expect(next.recordDebtor, ana);
        expect(next.fromDebtorPage, isTrue);
        final amountField = tester.widget<EditableText>(
          find.descendant(
            of: find.byType(OweMeAmountTextFormField),
            matching: find.byType(EditableText),
          ),
        );
        expect(amountField.controller.text, 'R\$ 32,00');
      },
    );

    testWidgets('the close button leaves the flow', (tester) async {
      await openFrom(tester, (context) => RecordFlow.start(context));

      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();

      expect(find.byType(RecordValueStepPage), findsNothing);
      expect(find.text('Abrir'), findsOneWidget);
    });
  });

  group('the debt review\'s description pencil', () {
    final draft = OweRecordDraft(
      oweType: OweType.debt,
      amount: const Money(cents: 3200),
      description: 'Almoço',
      date: DateTime(2026, 12, 9),
    );

    Finder descriptionPencil() => find
        .descendant(
          of: find
              .ancestor(
                of: find.text('Descrição: Almoço', findRichText: true),
                matching: find.byType(Row),
              )
              .first,
          matching: find.byIcon(Icons.edit),
        )
        .first;

    testWidgets(
      'opens the description step and returns the new description to the '
      'same review',
      (tester) async {
        await openFrom(
          tester,
          (context) => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => SetOweRecordInfoReviewContainer(
                oweRecordDraft: draft,
                recordDebtor: ana,
                oweRecordToEdit: null,
                fromDebtorPage: false,
              ),
            ),
          ),
        );

        await tester.tap(descriptionPencil());
        await tester.pumpAndSettle();
        expect(find.byType(RecordDescriptionStepPage), findsOneWidget);
        expect(find.text('Almoço'), findsOneWidget);

        await typeDescription(tester, 'Cinema');
        await tapContinue(tester);

        final review = tester.widget<SetOweRecordInfoReviewContainer>(
          find.byType(SetOweRecordInfoReviewContainer),
        );
        expect(review.recordDebtor, ana);
        expect(review.oweRecordDraft.description, 'Cinema');
        expect(review.oweRecordDraft.amount, const Money(cents: 3200));
        expect(review.oweRecordDraft.date, DateTime(2026, 12, 9));

        // The review was replaced, not stacked: back leaves it.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Abrir'), findsOneWidget);
      },
    );
  });

  group('the payment review\'s person pencil', () {
    final draft = PaymentRecordDraft(
      amount: const Money(cents: 9500),
      date: DateTime(2026, 12, 9),
      paymentMethod: PaymentMethod.pix,
    );

    Future<void> openReview(WidgetTester tester) => openFrom(
      tester,
      (context) => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => SetPaymentRecordInfoReviewContainer(
            paymentRecordDraft: draft,
            recordDebtor: ana,
            paymentRecordToEdit: null,
            fromDebtorPage: false,
          ),
        ),
      ),
    );

    Finder personPencil() => find
        .descendant(
          of: find
              .ancestor(
                of: find.text('Quem te pagou: Ana', findRichText: true),
                matching: find.byType(Row),
              )
              .first,
          matching: find.byIcon(Icons.edit),
        )
        .first;

    testWidgets(
      'opens the first step on "Me pagou" and returns the new person and '
      'amount to the same review',
      (tester) async {
        await openReview(tester);

        await tester.tap(personPencil());
        await tester.pumpAndSettle();
        expect(find.byType(RecordValueStepPage), findsOneWidget);
        expect(find.text('Quem te pagou?'), findsOneWidget);

        await tester.tap(find.text('Bia'));
        await typeAmount(tester, '5000');
        await tapContinue(tester);

        final review = tester.widget<SetPaymentRecordInfoReviewContainer>(
          find.byType(SetPaymentRecordInfoReviewContainer),
        );
        expect(review.recordDebtor, bia);
        expect(review.paymentRecordDraft.amount, const Money(cents: 5000));
        expect(review.paymentRecordDraft.paymentMethod, PaymentMethod.pix);
        expect(review.paymentRecordDraft.date, DateTime(2026, 12, 9));

        // The review was replaced, not stacked: back leaves it.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Abrir'), findsOneWidget);
      },
    );
  });
}
