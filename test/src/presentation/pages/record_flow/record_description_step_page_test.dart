import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/add_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_credits.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_debts.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/remove_favorite_description.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/description_step/record_description_step_bloc.dart';
import 'package:owe_me/src/presentation/models/drafts/record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/record_step.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_description_step_setup.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_description_step_page.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/description_step/record_description_field.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/description_step/record_favorite_chips.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_flow_footer.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_stepper.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';
import 'package:owe_me/src/presentation/widgets/shared/undo_snack_bar.dart';

class MockLoadDebtorFavoriteDebts extends Mock
    implements LoadDebtorFavoriteDebts {}

class MockLoadDebtorFavoriteCredits extends Mock
    implements LoadDebtorFavoriteCredits {}

class MockAddFavoriteDescription extends Mock
    implements AddFavoriteDescription {}

class MockRemoveFavoriteDescription extends Mock
    implements RemoveFavoriteDescription {}

class FakeDebtor extends Fake implements Debtor {}

class FakeFavoriteDescription extends Fake implements FavoriteDescription {}

class FakeAddFavoriteDescriptionParams extends Fake
    implements AddFavoriteDescriptionParams {}

FavoriteDescription favorite(int id, String description) {
  return FavoriteDescription.create(
    id: id,
    description: description,
    favoriteType: OweType.debt,
  ).asRight();
}

void main() {
  const screen = Size(390, 844);
  const amount = Money(cents: 3200);
  final ana = Debtor.create(id: 1, nickname: 'Ana Paula').asRight();

  // Most used first, as the repository returns them.
  final almoco = favorite(1, 'Almoço');
  final presenteDaBia = favorite(2, 'Presente da Bia');
  final vaquinha = favorite(3, 'Vaquinha do presente');
  final acai = favorite(4, 'Açaí');
  final favorites = [almoco, presenteDaBia, vaquinha, acai];

  late MockLoadDebtorFavoriteDebts loadFavoriteDebts;
  late MockAddFavoriteDescription addFavorite;
  late MockRemoveFavoriteDescription removeFavorite;
  late List<OweRecordDraft> continued;

  setUpAll(() {
    registerFallbackValue(FakeDebtor());
    registerFallbackValue(FakeFavoriteDescription());
    registerFallbackValue(FakeAddFavoriteDescriptionParams());
  });

  setUp(() {
    loadFavoriteDebts = MockLoadDebtorFavoriteDebts();
    addFavorite = MockAddFavoriteDescription();
    removeFavorite = MockRemoveFavoriteDescription();
    continued = [];
    when(() => loadFavoriteDebts(any()))
        .thenAnswer((_) async => Right(favorites));
    when(() => removeFavorite(any()))
        .thenAnswer((_) async => const Right(null));
  });

  Future<void> pumpStep(
    WidgetTester tester, {
    OweRecordDraft? draft,
    bool isEditingRecord = false,
    MediaQueryData mediaQuery = const MediaQueryData(),
  }) async {
    tester.view
      ..physicalSize = screen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final setup = RecordDescriptionStepSetup(
      debtor: ana,
      draft: draft ?? OweRecordDraft(oweType: OweType.debt, amount: amount),
      isEditingRecord: isEditingRecord,
    );
    await tester.pumpWidget(
      MediaQuery(
        data: mediaQuery.copyWith(size: screen),
        child: MaterialApp(
          theme: OweMeTheme.light,
          home: BlocProvider(
            create: (_) => RecordDescriptionStepBloc(
              setup: setup,
              loadDebtorFavoriteDebts: loadFavoriteDebts,
              loadDebtorFavoriteCredits: MockLoadDebtorFavoriteCredits(),
              addFavoriteDescription: addFavorite,
              removeFavoriteDescription: removeFavorite,
            )..add(const RecordDescriptionStepFavoritesRequested()),
            child: RecordDescriptionStepPage(
              onContinue: (context, draft) => continued.add(draft),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder descriptionText() => find.descendant(
    of: find.byType(RecordDescriptionField),
    matching: find.byType(TextField),
  );

  TextField field(WidgetTester tester) =>
      tester.widget<TextField>(descriptionText());

  /// Types [text] where the cursor is, as a keyboard sends it.
  Future<void> typeAtCursor(WidgetTester tester, String text) async {
    final value = field(tester).controller!.value;
    tester.testTextInput.updateEditingValue(
      value.replaced(value.selection, text),
    );
    await tester.pump();
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(descriptionText(), text);
    await tester.pumpAndSettle();
  }

  IconButton star(WidgetTester tester) => tester.widget<IconButton>(
    find.descendant(
      of: find.byType(RecordDescriptionField),
      matching: find.byType(IconButton),
    ),
  );

  List<FavoriteDescription> shownChips(WidgetTester tester) => tester
      .widget<RecordFavoriteChips>(find.byType(RecordFavoriteChips))
      .favorites;

  group('the header', () {
    testWidgets('shows "Nova anotação", a back arrow and step 2 of 3', (
      tester,
    ) async {
      await pumpStep(tester);

      expect(find.text('Nova anotação'), findsOneWidget);
      expect(find.byTooltip('Voltar'), findsOneWidget);
      final stepper = tester.widget<RecordStepper>(find.byType(RecordStepper));
      expect(stepper.steps, [
        RecordStep.value,
        RecordStep.description,
        RecordStep.review,
      ]);
      expect(stepper.current, RecordStep.description);
    });

    testWidgets('sums up the first step: person, type and amount', (
      tester,
    ) async {
      await pumpStep(tester);

      expect(find.text('Ana Paula'), findsOneWidget);
      expect(find.text(' · Me deve · '), findsOneWidget);
      expect(tester.widget<MoneyText>(find.byType(MoneyText)).amount, amount);
    });

    testWidgets('editing a saved record: "Editar anotação", no indicator', (
      tester,
    ) async {
      await pumpStep(tester, isEditingRecord: true);

      expect(find.text('Editar anotação'), findsOneWidget);
      expect(find.byType(RecordStepper), findsNothing);
    });
  });

  group('the field', () {
    testWidgets('opens with the keyboard closed and the placeholder', (
      tester,
    ) async {
      await pumpStep(tester);

      expect(tester.widget<TextField>(descriptionText()).autofocus, isFalse);
      expect(tester.testTextInput.hasAnyClients, isFalse);
      expect(find.text('Escreva ou escolha uma favorita'), findsOneWidget);
      expect(find.text('Descrição (opcional)'), findsOneWidget);
    });

    testWidgets('starts with the draft\'s description', (tester) async {
      await pumpStep(
        tester,
        draft: OweRecordDraft(
          oweType: OweType.debt,
          amount: amount,
          description: 'Cinema',
        ),
      );

      expect(
        tester.widget<TextField>(descriptionText()).controller?.text,
        'Cinema',
      );
    });

    testWidgets('the star is off while the field is empty', (tester) async {
      await pumpStep(tester);

      expect(star(tester).onPressed, isNull);
      expect(star(tester).isSelected, isFalse);
    });

    testWidgets('the keyboard\'s ✓ continues with the text', (tester) async {
      await pumpStep(tester);
      await type(tester, 'Uber');

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(continued.single.description, 'Uber');
    });

    testWidgets('past 100 characters, shows the error and stays', (
      tester,
    ) async {
      await pumpStep(tester);
      await type(tester, 'a' * 101);

      expect(
        find.text('A descrição não pode ter mais de 100 caracteres.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(continued, isEmpty);
    });
  });

  group('the favorites', () {
    testWidgets('fill the screen, most used first, with "Editar" and the hint '
        '(AnotarDescricao)', (tester) async {
      await pumpStep(tester);

      expect(find.text('Favoritas · 4'), findsOneWidget);
      expect(find.text('Mais usadas primeiro'), findsOneWidget);
      expect(find.text('Editar'), findsOneWidget);
      expect(shownChips(tester), favorites);
      expect(
        find.text(
          'Para guardar uma descrição nova, escreva acima e toque na estrela.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('with none yet, explain the star (AnotarDescricaoVazia)', (
      tester,
    ) async {
      when(() => loadFavoriteDebts(any()))
          .thenAnswer((_) async => const Right([]));

      await pumpStep(tester);

      expect(find.text('Nenhuma favorita ainda'), findsOneWidget);
      expect(
        find.text(
          'Escreva a descrição acima e toque na estrela ao lado do campo. '
          'Da próxima vez ela aparece aqui, pronta para um toque.',
        ),
        findsOneWidget,
      );
      expect(find.byType(RecordFavoriteChips), findsNothing);
      expect(find.text('Editar'), findsNothing);
      expect(find.text('Continuar'), findsOneWidget);
    });
  });

  group('tapping a favorite (#88)', () {
    testWidgets('puts its text in the field, focused, with the cursor at the '
        'end and the keyboard open, and stays', (tester) async {
      await pumpStep(tester);

      await tester.tap(find.text('Açaí'));
      await tester.pumpAndSettle();

      expect(continued, isEmpty);
      expect(find.byType(RecordDescriptionStepPage), findsOneWidget);
      expect(field(tester).controller!.text, 'Açaí');
      expect(
        field(tester).controller!.selection,
        TextSelection.collapsed(offset: 'Açaí'.length),
      );
      expect(field(tester).focusNode!.hasFocus, isTrue);
      expect(tester.testTextInput.isVisible, isTrue);
    });

    testWidgets('filters the favorites to its text and fills the star, as if '
        'it had been typed', (tester) async {
      await pumpStep(tester);

      await tester.tap(find.text('Presente da Bia'));
      await tester.pumpAndSettle();

      expect(find.text('1 favorita com “Presente da Bia”'), findsOneWidget);
      expect(shownChips(tester), [presenteDaBia]);
      expect(star(tester).isSelected, isTrue);
      expect(
        find.descendant(
          of: find.byType(RecordFavoriteChips),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );
    });

    testWidgets('replaces what was typed', (tester) async {
      await pumpStep(tester);
      await type(tester, 'presente');

      await tester.tap(find.text('Vaquinha do presente'));
      await tester.pumpAndSettle();

      expect(field(tester).controller!.text, 'Vaquinha do presente');
    });

    testWidgets('typing goes on after its text, and "Continuar" moves on with '
        'all of it', (tester) async {
      await pumpStep(tester);
      await tester.tap(find.text('Almoço'));
      await tester.pumpAndSettle();

      await typeAtCursor(tester, ' c');
      await typeAtCursor(tester, 'om');
      await typeAtCursor(tester, ' a Ana');
      await tester.pumpAndSettle();

      expect(field(tester).controller!.text, 'Almoço com a Ana');
      expect(star(tester).isSelected, isFalse);
      expect(continued, isEmpty);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(continued.single.description, 'Almoço com a Ana');
      expect(continued.single.amount, amount);
    });

    testWidgets('the keyboard\'s ✓ moves on with it', (tester) async {
      await pumpStep(tester);
      await tester.tap(find.text('Almoço'));
      await tester.pumpAndSettle();

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(continued.single.description, 'Almoço');
    });
  });

  group('typing', () {
    testWidgets('filters the favorites (AnotarDescricaoBusca)', (tester) async {
      await pumpStep(tester);

      await type(tester, 'presente');

      expect(find.text('2 favoritas com “presente”'), findsOneWidget);
      expect(find.text('Mais usadas primeiro'), findsOneWidget);
      expect(shownChips(tester), [presenteDaBia, vaquinha]);
      expect(find.text('Almoço'), findsNothing);
      expect(find.text('Editar'), findsNothing);
      // The star is hollow and on: the text is not a favorite yet.
      expect(star(tester).onPressed, isNotNull);
      expect(star(tester).isSelected, isFalse);
    });

    testWidgets('ignores accents and case, and names a single result', (
      tester,
    ) async {
      await pumpStep(tester);

      await type(tester, 'ACAI');

      expect(find.text('1 favorita com “ACAI”'), findsOneWidget);
      expect(shownChips(tester), [acai]);
    });

    testWidgets('with no match, leaves just the text and "Continuar"', (
      tester,
    ) async {
      await pumpStep(tester);

      await type(tester, 'Gasolina');

      expect(find.byType(RecordFavoriteChips), findsNothing);
      expect(find.textContaining('favoritas com'), findsNothing);
      expect(find.textContaining('Favoritas ·'), findsNothing);
      expect(find.text('Continuar'), findsOneWidget);
    });

    testWidgets('"Continuar" never repeats the text', (tester) async {
      await pumpStep(tester);

      await type(tester, 'Presente de Natal');

      expect(find.text('Continuar'), findsOneWidget);
      expect(find.textContaining('Continuar com'), findsNothing);
    });
  });

  group('the star', () {
    final natal = favorite(9, 'Presente de Natal');

    setUp(() {
      when(() => addFavorite(any())).thenAnswer((_) async => Right(natal));
    });

    testWidgets('saves the text, fills in and selects its chip, with an undo '
        'snackbar (AnotarDescricaoEstrela)', (tester) async {
      await pumpStep(tester);
      await type(tester, 'Presente de Natal');
      when(() => loadFavoriteDebts(any()))
          .thenAnswer((_) async => Right([...favorites, natal]));

      await tester.tap(find.byTooltip('Salvar como favorita'));
      await tester.pumpAndSettle();

      expect(
        find.text('“Presente de Natal” salva nas favoritas'),
        findsOneWidget,
      );
      expect(find.text('Desfazer'), findsOneWidget);
      expect(
        tester.widget<SnackBar>(find.byType(SnackBar)).duration,
        UndoSnackBar.duration,
      );
      expect(star(tester).isSelected, isTrue);
      expect(find.byTooltip('Tirar das favoritas'), findsOneWidget);
      expect(find.text('1 favorita com “Presente de Natal”'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(RecordFavoriteChips),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();

      verify(() => removeFavorite(natal)).called(1);
      expect(star(tester).isSelected, isFalse);
    });

    testWidgets('the snackbar keeps clear of "Continuar"', (tester) async {
      await pumpStep(
        tester,
        mediaQuery: const MediaQueryData(
          padding: EdgeInsets.only(bottom: 34),
          viewPadding: EdgeInsets.only(bottom: 34),
        ),
      );
      await type(tester, 'Presente de Natal');

      await tester.tap(find.byTooltip('Salvar como favorita'));
      await tester.pumpAndSettle();

      // The SnackBar's own box includes its margin; the bar is its Material.
      final bar = find
          .descendant(
            of: find.byType(SnackBar),
            matching: find.byType(Material),
          )
          .first;
      expect(
        tester.getRect(bar).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(RecordFlowFooter)).top),
      );
    });
  });

  group('editing the favorites (AnotarDescricaoEditar)', () {
    Future<void> startEditing(WidgetTester tester) async {
      await pumpStep(tester);
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
    }

    testWidgets('gives each chip a ✕ and hides the field and "Continuar"', (
      tester,
    ) async {
      await startEditing(tester);

      expect(find.text('Editando favoritas · 4'), findsOneWidget);
      expect(find.text('Concluir'), findsOneWidget);
      expect(
        find.text(
          'Toque no ✕ para tirar das favoritas. As anotações antigas não '
          'mudam.',
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('Tirar Almoço das favoritas'), findsOneWidget);
      expect(find.byType(RecordDescriptionField), findsNothing);
      expect(find.text('Continuar'), findsNothing);
    });

    testWidgets('the ✕ takes a favorite out, and "Desfazer" brings it back', (
      tester,
    ) async {
      final almocoAgain = favorite(10, 'Almoço');
      when(() => addFavorite(any()))
          .thenAnswer((_) async => Right(almocoAgain));
      await startEditing(tester);

      await tester.tap(find.byTooltip('Tirar Almoço das favoritas'));
      await tester.pumpAndSettle();

      verify(() => removeFavorite(almoco)).called(1);
      expect(find.text('“Almoço” saiu das favoritas'), findsOneWidget);
      expect(find.text('Editando favoritas · 3'), findsOneWidget);

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();

      expect(find.text('Editando favoritas · 4'), findsOneWidget);
      expect(shownChips(tester).first, almocoAgain);
    });

    testWidgets('"Concluir" brings back the field and "Continuar"', (
      tester,
    ) async {
      await startEditing(tester);

      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();

      expect(find.byType(RecordDescriptionField), findsOneWidget);
      expect(find.text('Continuar'), findsOneWidget);
      expect(find.text('Favoritas · 4'), findsOneWidget);
    });

    testWidgets('tapping a chip does nothing: it neither fills the field nor '
        'moves on', (tester) async {
      await startEditing(tester);

      await tester.tap(find.text('Almoço'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();

      expect(field(tester).controller!.text, isEmpty);
      expect(field(tester).focusNode!.hasFocus, isFalse);
      expect(find.text('Favoritas · 4'), findsOneWidget);
      expect(continued, isEmpty);
      verifyNever(() => removeFavorite(any()));
    });

    testWidgets('back leaves the editing, not the step', (tester) async {
      await startEditing(tester);

      await tester.tap(find.byTooltip('Voltar'));
      await tester.pumpAndSettle();

      expect(find.byType(RecordDescriptionStepPage), findsOneWidget);
      expect(find.byType(RecordDescriptionField), findsOneWidget);
    });
  });

  testWidgets('"Continuar" sits above the iPhone home indicator', (
    tester,
  ) async {
    await pumpStep(
      tester,
      mediaQuery: const MediaQueryData(
        padding: EdgeInsets.only(bottom: 34),
        viewPadding: EdgeInsets.only(bottom: 34),
      ),
    );

    expect(
      tester.getBottomLeft(find.widgetWithText(FilledButton, 'Continuar')).dy,
      lessThanOrEqualTo(844 - 34 - 16),
    );
  });
}
