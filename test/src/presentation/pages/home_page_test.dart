import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/failures/debtor_failures.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/add_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_credits.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_debts.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/remove_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/notifiers/generated_records_notifier.dart';
import 'package:owe_me/src/presentation/blocs/debtor/debtor_bloc.dart';
import 'package:owe_me/src/presentation/blocs/home_debtors/home_debtors_bloc.dart';
import 'package:owe_me/src/presentation/blocs/new_person/new_person_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/description_step/record_description_step_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/value_step/record_value_step_bloc.dart';
import 'package:owe_me/src/presentation/containers/home_container.dart';
import 'package:owe_me/src/presentation/containers/record_flow/record_value_step_container.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_description_step_setup.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/pages/debtor_page.dart';
import 'package:owe_me/src/presentation/navigation/app_route_observer.dart';
import 'package:owe_me/src/presentation/pages/home_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_description_step_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_value_step_page.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_person_row.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_summary_card.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/new_person_sheet.dart';

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockAddDebtor extends Mock implements AddDebtor {}

class MockLoadDebtorRecurringOweRecords extends Mock
    implements LoadDebtorRecurringOweRecords {}

class MockLoadDebtorMonetaryRecordHistory extends Mock
    implements LoadDebtorMonetaryRecordHistory {}

class MockRemoveMonetaryRecordAndUpdateDebtor extends Mock
    implements RemoveMonetaryRecordAndUpdateDebtor {}

class MockLoadDebtorFavoriteDebts extends Mock
    implements LoadDebtorFavoriteDebts {}

class MockLoadDebtorFavoriteCredits extends Mock
    implements LoadDebtorFavoriteCredits {}

class MockAddFavoriteDescription extends Mock
    implements AddFavoriteDescription {}

class MockRemoveFavoriteDescription extends Mock
    implements RemoveFavoriteDescription {}

/// A person with no recurrences.
MockLoadDebtorRecurringOweRecords loadNoRecurrences() {
  final load = MockLoadDebtorRecurringOweRecords();
  when(() => load(any())).thenAnswer((_) async => const Right([]));
  return load;
}

void main() {
  final getIt = GetIt.instance;
  late GeneratedRecordsNotifier generatedRecords;

  Debtor person(int id, String nickname, {int cents = 0}) => Debtor.create(
    id: id,
    nickname: nickname,
    totalDebt: Money(cents: cents),
  ).asRight();

  final ana = person(1, 'Ana');

  // Stands in for the debtors table: adding a person appends them.
  late List<Debtor> storedPeople;

  // When true, loading the people fails, as a broken database would.
  late bool loadingFails;

  setUpAll(() {
    registerFallbackValue(ana);
  });

  setUp(() {
    storedPeople = [ana];
    loadingFails = false;

    final loadDebtors = MockLoadDebtors();
    when(() => loadDebtors()).thenAnswer(
      (_) async => loadingFails
          ? const Left(DefaultFailure())
          : Right(List.of(storedPeople)),
    );

    final addDebtor = MockAddDebtor();
    when(() => addDebtor(debtor: any(named: 'debtor')))
        .thenAnswer((invocation) async {
          final person = invocation.namedArguments[#debtor] as Debtor;
          if (storedPeople.any((saved) => saved.hasNickname(person.nickname))) {
            return const Left(DebtorNicknameAlreadyExistsFailure());
          }
          final saved = person.copyWith(id: storedPeople.length + 1).asRight();
          storedPeople.add(saved);
          return Right(saved);
        });

    final loadHistory = MockLoadDebtorMonetaryRecordHistory();
    when(() => loadHistory(any()))
        .thenAnswer((_) async => const Right(<MonetaryRecord>[]));

    // The record flow's second step, where the first record goes on to.
    final loadFavoriteDebts = MockLoadDebtorFavoriteDebts();
    when(() => loadFavoriteDebts(any()))
        .thenAnswer((_) async => const Right([]));

    generatedRecords = GeneratedRecordsNotifier();
    getIt
      ..registerSingleton<GeneratedRecordsNotifier>(generatedRecords)
      ..registerFactory<HomeDebtorsBloc>(
        () => HomeDebtorsBloc(loadDebtors: loadDebtors),
      )
      ..registerFactory<NewPersonBloc>(
        () => NewPersonBloc(addDebtor: addDebtor, loadDebtors: loadDebtors),
      )
      ..registerFactory<DebtorBloc>(
        () => DebtorBloc(
          loadDebtors: loadDebtors,
          loadDebtorMonetaryRecordHistory: loadHistory,
          loadDebtorRecurringOweRecords: loadNoRecurrences(),
          removeMonetaryRecordAndUpdateDebtor:
              MockRemoveMonetaryRecordAndUpdateDebtor(),
        ),
      )
      ..registerFactoryParam<RecordValueStepBloc, RecordValueStepSetup, void>(
        (setup, _) => RecordValueStepBloc(
          setup: setup,
          loadDebtors: loadDebtors,
          addDebtor: addDebtor,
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
      );
  });

  tearDown(() => getIt.reset());

  /// Opens Home on a phone-sized screen, with a home indicator at the bottom.
  Future<void> openHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 48, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 48, bottom: 34);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        // Home reloads when the user comes back to it, as in the app.
        navigatorObservers: [appRouteObserver],
        home: const HomeContainer(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> addPersonInSheet(WidgetTester tester, String nickname) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(NewPersonSheet),
        matching: find.byType(TextField),
      ),
      nickname,
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  final anotar = find.byType(FloatingActionButton);

  group('after recurring records were created on start or resume', () {
    testWidgets('Home reloads and shows the new balances', (tester) async {
      storedPeople = [person(1, 'Ana Paula', cents: 9500)];
      await openHome(tester);
      expect(
        tester.widget<HomePersonRow>(find.byType(HomePersonRow)).person,
        person(1, 'Ana Paula', cents: 9500),
      );

      // The Streaming of the month was created: R\$ 15,00 more.
      storedPeople = [person(1, 'Ana Paula', cents: 11000)];
      generatedRecords.notify(1);
      await tester.pumpAndSettle();

      expect(
        tester.widget<HomePersonRow>(find.byType(HomePersonRow)).person,
        person(1, 'Ana Paula', cents: 11000),
      );
    });
  });

  group('with people', () {
    testWidgets(
      'shows the brand, the card with both totals, and the people in the Home\'s order',
      (tester) async {
        storedPeople = [
          person(1, 'Bia'),
          person(2, 'Marcos', cents: -8000),
          person(3, 'Ana Paula', cents: 9500),
          person(4, 'Tio Carlos', cents: 120000),
        ];
        await openHome(tester);

        expect(find.text('OweMe'), findsOneWidget);
        expect(find.byType(HomeSummaryCard), findsOneWidget);
        expect(find.text('2 pessoas'), findsOneWidget);
        expect(find.text('1 pessoa'), findsOneWidget);
        expect(find.text('Pessoas'), findsOneWidget);

        final rows = tester
            .widgetList<HomePersonRow>(find.byType(HomePersonRow))
            .map((row) => row.person.nickname);
        expect(rows, ['Tio Carlos', 'Ana Paula', 'Marcos', 'Bia']);
      },
    );

    testWidgets('says "Pessoas", never "Devedores"', (tester) async {
      await openHome(tester);

      expect(find.textContaining('evedor'), findsNothing);
    });

    testWidgets(
      'the "+" next to "Pessoas" opens "Nova pessoa", and the new person shows up on Home',
      (tester) async {
        await openHome(tester);

        await tester.tap(find.byTooltip('Adicionar pessoa'));
        await tester.pumpAndSettle();
        expect(find.byType(NewPersonSheet), findsOneWidget);

        await addPersonInSheet(tester, 'Júlia');

        expect(find.byType(NewPersonSheet), findsNothing);
        expect(find.text('Ana'), findsOneWidget);
        expect(find.text('Júlia'), findsOneWidget);
      },
    );

    testWidgets(
      'a duplicate offers "Abrir Ana", which opens her page on top of Home',
      (tester) async {
        await openHome(tester);

        await tester.tap(find.byTooltip('Adicionar pessoa'));
        await tester.pumpAndSettle();
        await addPersonInSheet(tester, 'ANA');
        await tester.tap(find.text('Abrir Ana'));
        await tester.pumpAndSettle();

        expect(tester.widget<DebtorPage>(find.byType(DebtorPage)).debtor, ana);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);
        expect(find.text('Ana'), findsOneWidget);
      },
    );

    testWidgets('tapping a row opens that person\'s page', (tester) async {
      final marcos = person(2, 'Marcos', cents: -8000);
      storedPeople = [ana, marcos];
      await openHome(tester);

      await tester.tap(find.text('Marcos'));
      await tester.pumpAndSettle();

      expect(tester.widget<DebtorPage>(find.byType(DebtorPage)).debtor, marcos);
    });

    testWidgets(
      '"Anotar" opens the record flow on "Me deve", with no person chosen',
      (tester) async {
        await openHome(tester);

        await tester.tap(find.text('Anotar'));
        await tester.pumpAndSettle();

        expect(find.byType(RecordValueStepPage), findsOneWidget);
        final setup = tester
            .widget<RecordValueStepContainer>(
              find.byType(RecordValueStepContainer),
            )
            .setup;
        expect(setup.mode, RecordValueStepMode.create);
        expect(setup.kind, RecordKind.theyOweMe);
        expect(setup.debtor, isNull);
      },
    );

    testWidgets('scrolled to the end, the last row sits clear of "Anotar"', (
      tester,
    ) async {
      storedPeople = [
        for (var id = 1; id <= 15; id++) person(id, 'Pessoa $id'),
      ];
      await openHome(tester);

      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();

      final lastRow = tester.getRect(find.text('Pessoa 15'));
      expect(lastRow.bottom, lessThanOrEqualTo(tester.getRect(anotar).top));
    });

    testWidgets('a snackbar floats above "Anotar" (HomeConfirmado)', (
      tester,
    ) async {
      await openHome(tester);

      ScaffoldMessenger.of(tester.element(find.byType(HomePage)))
          .showSnackBar(const SnackBar(content: Text('Débito registrado')));
      await tester.pumpAndSettle();

      final snackBar = tester.getRect(find.byType(SnackBar));
      expect(snackBar.bottom, lessThanOrEqualTo(tester.getRect(anotar).top));
      expect(anotar, findsOneWidget);
    });
  });

  group('with no people (HomeVazia)', () {
    setUp(() => storedPeople = []);

    testWidgets('says the notebook is blank and offers both ways in', (
      tester,
    ) async {
      await openHome(tester);

      expect(find.text('Sua caderneta está em branco'), findsOneWidget);
      expect(
        find.text(
          'Anote o que você comprou para alguém. Se a pessoa ainda não está '
          'aqui, ela é criada na mesma tela.',
        ),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(FilledButton, 'Fazer a primeira anotação'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(TextButton, 'Só adicionar uma pessoa'),
        findsOneWidget,
      );
      // At least 52 px: the test font wraps the label, and the button grows.
      final firstRecord = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Fazer a primeira anotação'),
      );
      expect(firstRecord.style!.minimumSize!.resolve({})!.height, 52);
    });

    testWidgets('has no "Anotar" button', (tester) async {
      await openHome(tester);

      expect(anotar, findsNothing);
    });

    testWidgets(
      '"Fazer a primeira anotação" opens the record flow\'s "Primeira '
      'anotação", which asks for the person\'s name',
      (tester) async {
        await openHome(tester);

        await tester.tap(find.text('Fazer a primeira anotação'));
        await tester.pumpAndSettle();

        expect(find.byType(RecordValueStepPage), findsOneWidget);
        expect(find.text('Primeira anotação'), findsOneWidget);
        expect(find.text('Nome da pessoa'), findsOneWidget);
      },
    );

    testWidgets(
      'the first record\'s person, saved on "Continuar", is on Home when the '
      'user turns back',
      (tester) async {
        await openHome(tester);
        await tester.tap(find.text('Fazer a primeira anotação'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, '15000');
        await tester.enterText(find.byType(TextField).last, 'Júlia');
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
        expect(find.byType(RecordDescriptionStepPage), findsOneWidget);

        await tester.tap(find.byTooltip('Voltar'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Fechar'));
        await tester.pumpAndSettle();

        expect(find.text('Sua caderneta está em branco'), findsNothing);
        expect(find.text('Júlia'), findsOneWidget);
        expect(anotar, findsOneWidget);
      },
    );

    testWidgets(
      '"Só adicionar uma pessoa" opens "Nova pessoa", and Home then lists '
      'the person',
      (tester) async {
        await openHome(tester);

        await tester.tap(find.text('Só adicionar uma pessoa'));
        await tester.pumpAndSettle();
        expect(find.byType(NewPersonSheet), findsOneWidget);

        await addPersonInSheet(tester, 'Júlia');

        expect(find.text('Sua caderneta está em branco'), findsNothing);
        expect(find.text('Júlia'), findsOneWidget);
        expect(anotar, findsOneWidget);
      },
    );
  });

  group('when loading fails', () {
    testWidgets('says so, with no "Anotar" button', (tester) async {
      loadingFails = true;
      await openHome(tester);

      expect(find.text('Não deu para abrir sua caderneta'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(anotar, findsNothing);
    });

    testWidgets(
      'matches HomeErro: the title, the reassurance and a 52 px "Tentar de '
      'novo"',
      (tester) async {
        loadingFails = true;
        await openHome(tester);

        expect(
          find.text(
            'Seus dados continuam salvos neste aparelho. Tente de novo; se não '
            'resolver, feche e abra o app.',
          ),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.error_outline), findsOneWidget);
        final retry = find.ancestor(
          of: find.text('Tentar de novo'),
          matching: find.byType(FilledButton),
        );
        expect(
          find.descendant(of: retry, matching: find.byIcon(Icons.refresh)),
          findsOneWidget,
        );
        expect(tester.getSize(retry).height, 52);
      },
    );

    testWidgets('"Tentar de novo" loads the people again', (tester) async {
      loadingFails = true;
      await openHome(tester);

      loadingFails = false;
      await tester.tap(find.text('Tentar de novo'));
      await tester.pumpAndSettle();

      expect(find.text('Não deu para abrir sua caderneta'), findsNothing);
      expect(find.text('Ana'), findsOneWidget);
      expect(anotar, findsOneWidget);
    });
  });

  // Last in the file: it loads Inter, which then stays loaded, so the tests
  // above keep the test font, whose glyphs are all 1em wide.
  group('at 1.3× text, in Inter', () {
    // As long as a nickname can be (`NicknameRules.maxLength`).
    const longNickname = 'Maria Aparecida dos Santos Albuquerque de Oliveira';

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
      'the list fits, with long nicknames cut with "…" and the largest '
      'balances',
      (tester) async {
        storedPeople = [
          person(1, longNickname, cents: Money.max.cents),
          person(2, 'Tio Carlos', cents: -Money.max.cents),
          person(3, 'Bia'),
        ];
        await openHome(tester);

        expect(tester.takeException(), isNull);
        final name = tester.widget<Text>(find.text(longNickname));
        expect(name.overflow, TextOverflow.ellipsis);
        expect(name.maxLines, 1);
      },
    );

    testWidgets('the empty state fits', (tester) async {
      storedPeople = [];
      await openHome(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Fazer a primeira anotação'), findsOneWidget);
    });

    testWidgets('the error state fits', (tester) async {
      loadingFails = true;
      await openHome(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Tentar de novo'), findsOneWidget);
    });
  });
}
