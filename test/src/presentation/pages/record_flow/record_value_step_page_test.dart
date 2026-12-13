import 'package:dartz/dartz.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/failures/debtor_failures.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/blocs/new_person/new_person_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/value_step/record_value_step_bloc.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_value_step_page.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_choice_chip.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_stepper.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/new_person_sheet.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_amount_field.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/value_step/record_new_person_field.dart';
import 'package:owe_me/src/presentation/widgets/shared/person_avatar.dart';

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockAddDebtor extends Mock implements AddDebtor {}

class FakeDebtor extends Fake implements Debtor {}

void main() {
  const screen = Size(390, 844);
  const palette = OweMePalette.light;
  final ana = Debtor.create(id: 1, nickname: 'Ana Paula').asRight();
  final carlos = Debtor.create(id: 2, nickname: 'Tio Carlos').asRight();
  final bia = Debtor.create(id: 3, nickname: 'Bia').asRight();

  late MockLoadDebtors loadDebtors;
  late MockAddDebtor addDebtor;
  late List<RecordValueStepResult> continued;

  setUpAll(() => registerFallbackValue(FakeDebtor()));

  setUp(() {
    loadDebtors = MockLoadDebtors();
    addDebtor = MockAddDebtor();
    continued = [];
    when(() => loadDebtors()).thenAnswer((_) async => Right([ana, carlos]));
    // The "Nova pessoa" chip opens the sheet, which takes its bloc from here.
    GetIt.instance.registerFactory<NewPersonBloc>(
      () => NewPersonBloc(addDebtor: addDebtor, loadDebtors: loadDebtors),
    );
  });

  tearDown(() => GetIt.instance.reset());

  Future<void> pumpStep(
    WidgetTester tester, {
    RecordValueStepSetup setup = const RecordValueStepSetup(),
    MediaQueryData mediaQuery = const MediaQueryData(),
  }) async {
    tester.view
      ..physicalSize = screen
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MediaQuery(
        data: mediaQuery.copyWith(size: screen),
        child: MaterialApp(
          theme: OweMeTheme.light,
          home: BlocProvider(
            create: (_) => RecordValueStepBloc(
              setup: setup,
              loadDebtors: loadDebtors,
              addDebtor: addDebtor,
            )..add(const RecordValueStepLoadDebtorsRequested()),
            child: RecordValueStepPage(
              onContinue: (context, result) => continued.add(result),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// With people, the first one comes chosen (#88): only a failed load
  /// leaves nobody chosen.
  void failLoadingPeople() {
    when(() => loadDebtors()).thenAnswer((_) async => Left(DefaultFailure()));
  }

  Finder amountText() => find.descendant(
    of: find.byType(RecordAmountField),
    matching: find.byType(TextField),
  );

  // The test font draws every glyph 1em wide, so the chips are wider than on
  // a phone and "Nova pessoa" starts past the screen's edge, where the list
  // keeps it built but offstage.
  Finder newPersonChip() => find.text('Nova pessoa', skipOffstage: false);

  Finder chipOf(String nickname) =>
      find.ancestor(of: find.text(nickname), matching: find.byType(InkWell));

  /// Whether the chip of [nickname] is drawn selected: a ✓ instead of the
  /// avatar.
  bool isChipSelected(WidgetTester tester, String nickname) {
    final chip = chipOf(nickname);
    final hasCheck = find
        .descendant(of: chip, matching: find.byIcon(Icons.check))
        .evaluate()
        .isNotEmpty;
    final hasAvatar = find
        .descendant(of: chip, matching: find.byType(PersonAvatar))
        .evaluate()
        .isNotEmpty;
    expect(hasCheck, isNot(hasAvatar));
    return hasCheck;
  }

  group('the header', () {
    testWidgets('shows "Nova anotação" with the steps of a debt', (
      tester,
    ) async {
      await pumpStep(tester);

      expect(find.text('Nova anotação'), findsOneWidget);
      expect(find.byTooltip('Fechar'), findsOneWidget);
      expect(find.byType(RecordStepper), findsOneWidget);
      expect(find.text('Descrição'), findsOneWidget);
    });

    testWidgets('drops the description step when "Me pagou" is chosen', (
      tester,
    ) async {
      await pumpStep(tester);

      await tester.tap(find.text('Me pagou'));
      await tester.pumpAndSettle();

      expect(find.text('Valor'), findsNWidgets(2)); // indicator and label
      expect(find.text('Descrição'), findsNothing);
      expect(find.text('Confira'), findsOneWidget);
    });

    testWidgets('editing a saved record: "Editar anotação", no indicator', (
      tester,
    ) async {
      await pumpStep(
        tester,
        setup: RecordValueStepSetup(
          mode: RecordValueStepMode.edit,
          debtor: ana,
          amount: const Money(cents: 3200),
        ),
      );

      expect(find.text('Editar anotação'), findsOneWidget);
      expect(find.byType(RecordStepper), findsNothing);
    });
  });

  group('the type buttons', () {
    testWidgets('start on "Me deve" and read as radio buttons', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpStep(tester);

      expect(
        tester.getSemantics(find.text('Me deve')),
        isSemantics(
          label: 'Me deve',
          isInMutuallyExclusiveGroup: true,
          hasCheckedState: true,
          isChecked: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('Eu devo')),
        isSemantics(
          label: 'Eu devo',
          isInMutuallyExclusiveGroup: true,
          hasCheckedState: true,
          isChecked: false,
        ),
      );
      semantics.dispose();
    });

    testWidgets('one tap switches the type', (tester) async {
      await pumpStep(tester);

      await tester.tap(find.text('Eu devo'));
      await tester.pumpAndSettle();

      final selected = tester.widget<Text>(find.text('Eu devo'));
      expect(selected.style!.fontWeight, FontWeight.w600);
      final unselected = tester.widget<Text>(find.text('Me deve'));
      expect(unselected.style!.fontWeight, FontWeight.w500);
    });

    testWidgets('from a payment review, the debts are dimmed and ignored', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpStep(
        tester,
        setup: RecordValueStepSetup(
          mode: RecordValueStepMode.review,
          kind: RecordKind.theyPaidMe,
          debtor: ana,
          amount: const Money(cents: 3200),
        ),
      );

      await tester.tap(find.text('Me deve'));
      await tester.pumpAndSettle();

      expect(find.text('Quem te pagou?'), findsOneWidget);
      expect(
        tester.getSemantics(find.text('Me deve')),
        isSemantics(hasEnabledState: true, isEnabled: false),
      );
      semantics.dispose();
    });
  });

  group('the person label', () {
    testWidgets('follows the type', (tester) async {
      await pumpStep(tester);
      expect(find.text('Quem te deve?'), findsOneWidget);

      await tester.tap(find.text('Eu devo'));
      await tester.pumpAndSettle();
      expect(find.text('Para quem você deve?'), findsOneWidget);
      expect(find.text('Quem te deve?'), findsNothing);

      await tester.tap(find.text('Me pagou'));
      await tester.pumpAndSettle();
      expect(find.text('Quem te pagou?'), findsOneWidget);

      await tester.tap(find.text('Me deve'));
      await tester.pumpAndSettle();
      expect(find.text('Quem te deve?'), findsOneWidget);
    });
  });

  group('the person chips', () {
    testWidgets('show everyone with an avatar, and the first chip chosen when '
        'opened from Home (#88)', (tester) async {
      await pumpStep(tester);

      expect(isChipSelected(tester, 'Ana Paula'), isTrue);
      expect(isChipSelected(tester, 'Tio Carlos'), isFalse);
      expect(newPersonChip(), findsOneWidget);
    });

    testWidgets('come with the only person chosen', (tester) async {
      when(() => loadDebtors()).thenAnswer((_) async => Right([bia]));

      await pumpStep(tester);

      expect(isChipSelected(tester, 'Bia'), isTrue);
    });

    testWidgets('come with the person the flow started from chosen', (
      tester,
    ) async {
      await pumpStep(tester, setup: RecordValueStepSetup(debtor: carlos));

      expect(isChipSelected(tester, 'Tio Carlos'), isTrue);
      expect(isChipSelected(tester, 'Ana Paula'), isFalse);
    });

    testWidgets('a tap chooses the person', (tester) async {
      await pumpStep(tester);

      await tester.tap(find.text('Tio Carlos'));
      await tester.pumpAndSettle();

      expect(isChipSelected(tester, 'Tio Carlos'), isTrue);
      final chip = tester.widget<Material>(
        find
            .ancestor(
              of: find.text('Tio Carlos'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(chip.color, palette.acentoFundo);
    });

    testWidgets('"Nova pessoa" opens the sheet and chooses who it adds', (
      tester,
    ) async {
      when(() => addDebtor(debtor: any(named: 'debtor')))
          .thenAnswer((_) async => Right(bia));
      await pumpStep(tester);
      when(() => loadDebtors())
          .thenAnswer((_) async => Right([ana, carlos, bia]));

      await tester.ensureVisible(newPersonChip());
      await tester.pumpAndSettle();
      await tester.tap(newPersonChip());
      await tester.pumpAndSettle();
      expect(find.byType(NewPersonSheet), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byType(NewPersonSheet),
          matching: find.byType(TextField),
        ),
        'Bia',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.byType(NewPersonSheet), findsNothing);
      final saved =
          verify(() => addDebtor(debtor: captureAny(named: 'debtor')))
                  .captured
                  .single
              as Debtor;
      expect(saved.nickname, 'Bia');
      expect(isChipSelected(tester, 'Bia'), isTrue);
    });

    testWidgets(
      'a nickname already taken offers "Usar Ana Paula", which chooses her '
      'here',
      (tester) async {
        when(() => addDebtor(debtor: any(named: 'debtor'))).thenAnswer(
          (_) async => const Left(DebtorNicknameAlreadyExistsFailure()),
        );
        await pumpStep(tester, setup: RecordValueStepSetup(debtor: carlos));

        await tester.ensureVisible(newPersonChip());
        await tester.pumpAndSettle();
        await tester.tap(newPersonChip());
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(NewPersonSheet),
            matching: find.byType(TextField),
          ),
          'ana paula',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(find.text('Abrir Ana Paula'), findsNothing);
        await tester.tap(find.text('Usar Ana Paula'));
        await tester.pumpAndSettle();

        expect(find.byType(NewPersonSheet), findsNothing);
        // Still on the step: nothing was pushed over it.
        expect(find.byType(RecordValueStepPage), findsOneWidget);
        await tester.ensureVisible(find.text('Ana Paula', skipOffstage: false));
        await tester.pumpAndSettle();
        expect(isChipSelected(tester, 'Ana Paula'), isTrue);
      },
    );

    testWidgets('closing "Nova pessoa" keeps the chosen person', (
      tester,
    ) async {
      await pumpStep(tester, setup: RecordValueStepSetup(debtor: ana));

      await tester.ensureVisible(newPersonChip());
      await tester.pumpAndSettle();
      await tester.tap(newPersonChip());
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(NewPersonSheet),
          matching: find.byTooltip('Fechar'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NewPersonSheet), findsNothing);
      verifyNever(() => addDebtor(debtor: any(named: 'debtor')));
      await tester.ensureVisible(find.text('Ana Paula', skipOffstage: false));
      await tester.pumpAndSettle();
      expect(isChipSelected(tester, 'Ana Paula'), isTrue);
    });

    group('then the focus', () {
      bool amountHasFocus(WidgetTester tester) =>
          tester.widget<TextField>(amountText()).focusNode!.hasFocus;

      // A tap that isn't a finger's, such as a mouse's or `adb shell input
      // tap`'s, takes the focus away from a text field on Android.
      const nonTouch = PointerDeviceKind.unknown;

      testWidgets('goes back to an empty amount, so typing fills it in', (
        tester,
      ) async {
        await pumpStep(tester);

        await tester.tap(find.text('Tio Carlos'), kind: nonTouch);
        await tester.pumpAndSettle();

        expect(amountHasFocus(tester), isTrue);
        tester.testTextInput.enterText('3200');
        await tester.pump();
        expect(
          tester.widget<TextField>(amountText()).controller!.text,
          '32,00',
        );
      });

      testWidgets('stays on an empty amount after a finger tap', (
        tester,
      ) async {
        await pumpStep(tester);

        await tester.tap(find.text('Tio Carlos'));
        await tester.pumpAndSettle();

        expect(amountHasFocus(tester), isTrue);
      });

      testWidgets('is left alone once an amount is typed: no keyboard comes '
          'back', (tester) async {
        await pumpStep(tester);
        await tester.enterText(amountText(), '3200');

        await tester.tap(find.text('Tio Carlos'), kind: nonTouch);
        await tester.pumpAndSettle();

        expect(amountHasFocus(tester), isFalse);
      });

      testWidgets('goes back to an empty amount after "Nova pessoa"', (
        tester,
      ) async {
        when(() => addDebtor(debtor: any(named: 'debtor')))
            .thenAnswer((_) async => Right(bia));
        await pumpStep(tester);
        when(() => loadDebtors())
            .thenAnswer((_) async => Right([ana, carlos, bia]));

        await tester.ensureVisible(newPersonChip());
        await tester.pumpAndSettle();
        await tester.tap(newPersonChip());
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(NewPersonSheet),
            matching: find.byType(TextField),
          ),
          'Bia',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(amountHasFocus(tester), isTrue);
      });

      testWidgets('stays put when the step starts with the person chosen', (
        tester,
      ) async {
        await pumpStep(tester, setup: RecordValueStepSetup(debtor: carlos));

        expect(amountHasFocus(tester), isTrue);
      });
    });

    testWidgets('a saved record keeps its person: no other chip, no "Nova '
        'pessoa"', (tester) async {
      await pumpStep(
        tester,
        setup: RecordValueStepSetup(
          mode: RecordValueStepMode.edit,
          debtor: ana,
        ),
      );

      expect(isChipSelected(tester, 'Ana Paula'), isTrue);
      expect(find.text('Tio Carlos', skipOffstage: false), findsNothing);
      expect(newPersonChip(), findsNothing);
    });
  });

  group('"Continuar"', () {
    testWidgets('shows no error before the first tap', (tester) async {
      await pumpStep(tester);

      expect(find.text('Escolha uma pessoa.'), findsNothing);
      expect(find.text('Digite um valor maior que zero.'), findsNothing);
    });

    testWidgets('with nothing filled in, shows both errors in red and stays', (
      tester,
    ) async {
      failLoadingPeople();
      await pumpStep(tester);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.text('Digite um valor maior que zero.'), findsOneWidget);
      expect(find.text('Escolha uma pessoa.'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Quem te deve?')).style!.color,
        palette.perigo,
      );
      expect(continued, isEmpty);
    });

    testWidgets('with only the amount typed, hands on the first person (#88)', (
      tester,
    ) async {
      await pumpStep(tester);
      await tester.enterText(amountText(), '3200');

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.text('Escolha uma pessoa.'), findsNothing);
      expect(continued, [
        RecordValueStepResult(
          kind: RecordKind.theyOweMe,
          debtor: ana,
          amount: const Money(cents: 3200),
        ),
      ]);
    });

    testWidgets('without a person, fails with the person error only', (
      tester,
    ) async {
      failLoadingPeople();
      await pumpStep(tester);
      await tester.enterText(amountText(), '3200');

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(find.text('Escolha uma pessoa.'), findsOneWidget);
      expect(find.text('Digite um valor maior que zero.'), findsNothing);
      expect(continued, isEmpty);
    });

    testWidgets('with every field filled in, hands them on', (tester) async {
      await pumpStep(tester, setup: RecordValueStepSetup(debtor: ana));

      await tester.tap(find.text('Eu devo'));
      await tester.enterText(amountText(), '3200');
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(continued, [
        RecordValueStepResult(
          kind: RecordKind.iOweThem,
          debtor: ana,
          amount: const Money(cents: 3200),
        ),
      ]);
    });

    testWidgets("the keyboard's ✓ does the same", (tester) async {
      await pumpStep(tester, setup: RecordValueStepSetup(debtor: ana));
      // The amount is the last field, so its key reads done (#43).
      expect(
        tester.widget<TextField>(amountText()).textInputAction,
        TextInputAction.done,
      );

      await tester.enterText(amountText(), '3200');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(continued, hasLength(1));
      expect(continued.single.amount, const Money(cents: 3200));
    });
  });

  group('the amount field', () {
    testWidgets('takes the focus, typing from the cents', (tester) async {
      await pumpStep(tester);

      final field = tester.widget<TextField>(amountText());
      expect(field.focusNode!.hasFocus, isTrue);
      expect(field.controller!.text, '0,00');

      await tester.enterText(amountText(), '123456');
      expect(
        tester.widget<TextField>(amountText()).controller!.text,
        '1.234,56',
      );
    });

    testWidgets('starts with the amount under review', (tester) async {
      await pumpStep(
        tester,
        setup: RecordValueStepSetup(
          mode: RecordValueStepMode.review,
          debtor: ana,
          amount: const Money(cents: 9500),
        ),
      );

      expect(tester.widget<TextField>(amountText()).controller!.text, '95,00');
    });
  });

  group('the "Continuar" button', () {
    Rect continueButton(WidgetTester tester) => tester.getRect(
      find.ancestor(
        of: find.text('Continuar'),
        matching: find.byType(FilledButton),
      ),
    );

    testWidgets('is 52 px tall and sits above the iPhone home indicator', (
      tester,
    ) async {
      await pumpStep(
        tester,
        mediaQuery: const MediaQueryData(
          padding: EdgeInsets.only(bottom: 34),
          viewPadding: EdgeInsets.only(bottom: 34),
        ),
      );

      expect(continueButton(tester).height, 52);
      expect(continueButton(tester).bottom, 844 - 34 - 16);
    });

    // The amount field takes focus on open, so this is how the step first
    // shows up on a phone.
    testWidgets('sits right above the keyboard, with no home-indicator gap', (
      tester,
    ) async {
      await pumpStep(
        tester,
        mediaQuery: const MediaQueryData(
          viewInsets: EdgeInsets.only(bottom: 300),
          viewPadding: EdgeInsets.only(bottom: 34),
        ),
      );

      expect(continueButton(tester).bottom, 844 - 300 - 16);
      expect(tester.takeException(), isNull);
    });
  });

  group('with nobody yet (PrimeiraAnotacao)', () {
    final saved = Debtor.create(id: 7, nickname: 'Ana Paula').asRight();

    setUp(() {
      when(() => loadDebtors()).thenAnswer((_) async => const Right([]));
      when(() => addDebtor(debtor: any(named: 'debtor')))
          .thenAnswer((_) async => Right(saved));
    });

    Finder nameField() => find.descendant(
      of: find.byType(RecordNewPersonField),
      matching: find.byType(TextField),
    );

    testWidgets(
      'shows "Primeira anotação" and a name field in place of the chips',
      (tester) async {
        await pumpStep(tester);

        expect(find.text('Primeira anotação'), findsOneWidget);
        expect(find.text('Nova anotação'), findsNothing);
        expect(find.text('Quem te deve?'), findsOneWidget);
        expect(find.text('Nome da pessoa'), findsOneWidget);
        expect(
          find.text('Pessoa nova: entra na sua lista ao continuar.'),
          findsOneWidget,
        );
        expect(newPersonChip(), findsNothing);
        expect(find.byIcon(Icons.person_add_alt), findsOneWidget);
      },
    );

    testWidgets("the amount's key reads next and moves on to the name (#43)", (
      tester,
    ) async {
      await pumpStep(tester);
      expect(
        tester.widget<TextField>(amountText()).textInputAction,
        TextInputAction.next,
      );
      expect(
        tester.widget<TextField>(nameField()).textInputAction,
        TextInputAction.done,
      );
      // What the keyboard was opened with: the amount takes the focus once
      // the step knows nobody is there, since a keyboard already open keeps
      // the key it was opened with.
      expect(
        tester.widget<TextField>(amountText()).focusNode!.hasFocus,
        isTrue,
      );
      expect(
        tester.testTextInput.setClientArgs!['inputAction'],
        'TextInputAction.next',
      );

      await tester.enterText(amountText(), '15000');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();

      expect(tester.widget<TextField>(nameField()).focusNode!.hasFocus, isTrue);
      expect(find.text('Digite o nome da pessoa.'), findsNothing);
      expect(continued, isEmpty);
    });

    testWidgets(
      '"Continuar" without a name shows the error, in red, and focuses the '
      'name',
      (tester) async {
        await pumpStep(tester);
        await tester.enterText(amountText(), '15000');

        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        expect(find.text('Digite o nome da pessoa.'), findsOneWidget);
        expect(
          find.text('Pessoa nova: entra na sua lista ao continuar.'),
          findsNothing,
        );
        expect(
          tester.widget<Text>(find.text('Quem te deve?')).style!.color,
          palette.perigo,
        );
        expect(
          tester.widget<TextField>(nameField()).focusNode!.hasFocus,
          isTrue,
        );
        verifyNever(() => addDebtor(debtor: any(named: 'debtor')));
        expect(continued, isEmpty);
      },
    );

    testWidgets(
      '"Continuar" with nothing filled in shows both errors and saves nobody',
      (tester) async {
        await pumpStep(tester);

        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        expect(find.text('Digite um valor maior que zero.'), findsOneWidget);
        expect(find.text('Digite o nome da pessoa.'), findsOneWidget);
        expect(find.text('Escolha uma pessoa.'), findsNothing);
        verifyNever(() => addDebtor(debtor: any(named: 'debtor')));
      },
    );

    testWidgets('"Continuar" saves the person and hands them on', (
      tester,
    ) async {
      await pumpStep(tester);
      await tester.enterText(amountText(), '15000');
      await tester.enterText(nameField(), 'Ana Paula');

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      final added =
          verify(() => addDebtor(debtor: captureAny(named: 'debtor')))
                  .captured
                  .single
              as Debtor;
      expect(added.nickname, 'Ana Paula');
      expect(continued, [
        RecordValueStepResult(
          kind: RecordKind.theyOweMe,
          debtor: saved,
          amount: const Money(cents: 15000),
        ),
      ]);
    });

    testWidgets("the name's ✓ does the same", (tester) async {
      await pumpStep(tester);
      await tester.enterText(amountText(), '15000');
      await tester.enterText(nameField(), 'Ana Paula');

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(continued.single.debtor, saved);
    });

    testWidgets('a name already taken goes on with whoever has it', (
      tester,
    ) async {
      when(() => addDebtor(debtor: any(named: 'debtor'))).thenAnswer(
        (_) async => const Left(DebtorNicknameAlreadyExistsFailure()),
      );
      await pumpStep(tester);
      when(() => loadDebtors()).thenAnswer((_) async => Right([ana]));
      await tester.enterText(amountText(), '15000');
      await tester.enterText(nameField(), 'ana paula');

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(continued.single.debtor, ana);
    });

    testWidgets('a failed save says so and stays', (tester) async {
      when(() => addDebtor(debtor: any(named: 'debtor'))).thenAnswer(
        (_) async => const Left(DebtorNicknameAlreadyExistsFailure()),
      );
      await pumpStep(tester);
      // The person who has the name can't be found either.
      when(() => loadDebtors()).thenAnswer((_) async => const Right([]));
      await tester.enterText(amountText(), '15000');
      await tester.enterText(nameField(), 'Ana Paula');

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(
        find.text('Não foi possível salvar. Tente de novo.'),
        findsOneWidget,
      );
      expect(continued, isEmpty);
    });
  });

  group('"Me pagou": the "Tudo" chip and its hint', () {
    const hint =
        'Escolha quem te pagou: aparece o “Tudo”, que preenche o saldo '
        'inteiro.';
    // Ana owes you R$ 95,00 (`AnotarValorPagou`).
    final owingAna = Debtor.create(
      id: 1,
      nickname: 'Ana Paula',
      totalDebt: const Money(cents: 9500),
    ).asRight();
    final wholeBalanceLabel =
        'Tudo: ${MoneyFormatter.toStringCurrency(const Money(cents: 9500))}';

    setUp(() {
      when(() => loadDebtors())
          .thenAnswer((_) async => Right([owingAna, carlos]));
    });

    Finder wholeBalanceChip() => find.byWidgetPredicate(
      (widget) =>
          widget is RecordChoiceChip && widget.label.startsWith('Tudo: '),
    );

    bool isWholeBalanceOn(WidgetTester tester) =>
        tester.widget<RecordChoiceChip>(wholeBalanceChip()).isSelected;

    String typedAmount(WidgetTester tester) =>
        tester.widget<TextField>(amountText()).controller!.text;

    Future<void> pumpPayment(WidgetTester tester, {Debtor? debtor}) => pumpStep(
      tester,
      setup: RecordValueStepSetup(kind: RecordKind.theyPaidMe, debtor: debtor),
    );

    testWidgets('with a person who owes you, sits beside the empty amount, '
        'off (AnotarValorPagou)', (tester) async {
      await pumpPayment(tester, debtor: owingAna);

      expect(find.text(wholeBalanceLabel), findsOneWidget);
      expect(isWholeBalanceOn(tester), isFalse);
      expect(typedAmount(tester), '0,00');
      expect(find.text(hint), findsNothing);
      // On the amount's line, to its right.
      final chip = tester.getRect(wholeBalanceChip());
      final field = tester.getRect(find.byType(RecordAmountField));
      expect(chip.left, greaterThan(field.right));
      expect(chip.bottom, closeTo(field.bottom, 1));
    });

    testWidgets('a tap fills in the whole balance and turns it on; typing '
        'turns it off', (tester) async {
      await pumpPayment(tester, debtor: owingAna);

      await tester.tap(wholeBalanceChip());
      await tester.pumpAndSettle();

      expect(typedAmount(tester), '95,00');
      expect(isWholeBalanceOn(tester), isTrue);
      expect(
        find.descendant(
          of: wholeBalanceChip(),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );

      await tester.enterText(amountText(), '8000');
      await tester.pumpAndSettle();

      expect(typedAmount(tester), '80,00');
      expect(isWholeBalanceOn(tester), isFalse);
    });

    testWidgets('opened from Home, shows the whole balance of the first '
        'person, who comes chosen (#88)', (tester) async {
      await pumpPayment(tester);

      expect(isChipSelected(tester, 'Ana Paula'), isTrue);
      expect(find.text(wholeBalanceLabel), findsOneWidget);
      expect(isWholeBalanceOn(tester), isFalse);
      expect(typedAmount(tester), '0,00');
      expect(find.text(hint), findsNothing);
    });

    testWidgets('with nobody chosen, the hint stands in for it '
        '(AnotarPagouSemPessoa)', (tester) async {
      failLoadingPeople();
      await pumpPayment(tester);

      expect(find.text(hint), findsOneWidget);
      expect(wholeBalanceChip(), findsNothing);
    });

    testWidgets('choosing a person who owes you brings it, and the amount '
        'keeps its text and focus', (tester) async {
      // Carlos, who owes nothing, comes first and so comes chosen.
      when(() => loadDebtors())
          .thenAnswer((_) async => Right([carlos, owingAna]));
      await pumpPayment(tester);

      expect(isChipSelected(tester, 'Tio Carlos'), isTrue);
      expect(wholeBalanceChip(), findsNothing);
      expect(find.text(hint), findsNothing);

      await tester.enterText(amountText(), '8000');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ana Paula'));
      await tester.pumpAndSettle();

      expect(find.text(hint), findsNothing);
      expect(find.text(wholeBalanceLabel), findsOneWidget);
      expect(typedAmount(tester), '80,00');
      expect(
        tester.widget<TextField>(amountText()).focusNode!.hasFocus,
        isTrue,
      );
    });

    testWidgets('neither shows for a person who owes nothing', (tester) async {
      await pumpPayment(tester, debtor: carlos);

      expect(wholeBalanceChip(), findsNothing);
      expect(find.text(hint), findsNothing);
    });

    testWidgets('neither shows for a debt', (tester) async {
      await pumpStep(tester, setup: RecordValueStepSetup(debtor: owingAna));
      expect(wholeBalanceChip(), findsNothing);

      await tester.tap(find.text('Me pagou'));
      await tester.pumpAndSettle();
      expect(find.text(wholeBalanceLabel), findsOneWidget);

      await tester.tap(find.text('Me deve'));
      await tester.pumpAndSettle();
      expect(wholeBalanceChip(), findsNothing);
    });

    testWidgets('"Continuar" hands on the whole balance', (tester) async {
      await pumpPayment(tester, debtor: owingAna);

      await tester.tap(wholeBalanceChip());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(continued.single.kind, RecordKind.theyPaidMe);
      expect(continued.single.amount, const Money(cents: 9500));
    });
  });

  // Last in the file: it loads Inter, which then stays loaded, so the tests
  // above keep the test font, whose glyphs are all 1em wide.
  group('at 1.3× text, in Inter', () {
    // As long as a nickname can be (`NicknameRules.maxLength`).
    const longNickname = 'Maria Aparecida dos Santos Albuquerque de Oliveira';
    final longPerson = Debtor.create(id: 4, nickname: longNickname).asRight();

    setUpAll(() async {
      final inter = FontLoader('Inter')
        ..addFont(rootBundle.load('assets/fonts/Inter[opsz,wght].ttf'));
      await inter.load();
    });

    setUp(() {
      final binding = TestWidgetsFlutterBinding.instance;
      binding.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(binding.platformDispatcher.clearTextScaleFactorTestValue);
    });

    testWidgets(
      'fits the chips, a long nickname cut with "…", and the largest amount',
      (tester) async {
        when(() => loadDebtors())
            .thenAnswer((_) async => Right([longPerson, ana]));
        await pumpStep(tester, setup: RecordValueStepSetup(debtor: longPerson));

        await tester.enterText(amountText(), '${Money.max.cents}');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(continued.single.amount, Money.max);
        final name = tester.widget<Text>(find.text(longNickname));
        expect(name.overflow, TextOverflow.ellipsis);
        expect(name.maxLines, 1);
      },
    );

    testWidgets('fits the "Tudo" chip of the largest balance, beside the '
        'amount', (tester) async {
      final richest = Debtor.create(
        id: 5,
        nickname: 'Bia',
        totalDebt: Money.max,
      ).asRight();
      when(() => loadDebtors()).thenAnswer((_) async => Right([richest]));
      await pumpStep(
        tester,
        setup: RecordValueStepSetup(
          kind: RecordKind.theyPaidMe,
          debtor: richest,
        ),
      );

      await tester.tap(find.textContaining('Tudo: '));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(continued.single.amount, Money.max);
    });

    testWidgets('fits the hint of a payment with nobody chosen', (
      tester,
    ) async {
      failLoadingPeople();
      await pumpStep(
        tester,
        setup: const RecordValueStepSetup(kind: RecordKind.theyPaidMe),
      );

      expect(tester.takeException(), isNull);
      expect(find.textContaining('Escolha quem te pagou'), findsOneWidget);
    });

    testWidgets('fits the errors (AnotarErro)', (tester) async {
      failLoadingPeople();
      await pumpStep(tester);

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Escolha uma pessoa.'), findsOneWidget);
    });

    testWidgets('fits the first record, its hint and its error', (
      tester,
    ) async {
      when(() => loadDebtors()).thenAnswer((_) async => const Right([]));
      await pumpStep(tester);
      expect(tester.takeException(), isNull);
      expect(
        find.text('Pessoa nova: entra na sua lista ao continuar.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Digite o nome da pessoa.'), findsOneWidget);
    });
  });
}
