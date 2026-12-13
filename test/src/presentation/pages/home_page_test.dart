import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/failures/debtor_failures.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/presentation/blocs/debtor/debtor_bloc.dart';
import 'package:owe_me/src/presentation/blocs/home_debtors/home_debtors_bloc.dart';
import 'package:owe_me/src/presentation/blocs/new_person/new_person_bloc.dart';
import 'package:owe_me/src/presentation/containers/home_container.dart';
import 'package:owe_me/src/presentation/pages/debtor_page.dart';
import 'package:owe_me/src/presentation/pages/home_page.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/new_person_sheet.dart';

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockAddDebtor extends Mock implements AddDebtor {}

class MockLoadDebtorMonetaryRecordHistory extends Mock
    implements LoadDebtorMonetaryRecordHistory {}

class MockRemoveMonetaryRecordAndUpdateDebtor extends Mock
    implements RemoveMonetaryRecordAndUpdateDebtor {}

void main() {
  final getIt = GetIt.instance;

  final ana = Debtor.create(id: 1, nickname: 'Ana').asRight();

  // Stands in for the debtors table: adding a person appends them.
  late List<Debtor> storedPeople;

  setUpAll(() {
    registerFallbackValue(ana);
  });

  setUp(() {
    storedPeople = [ana];

    final loadDebtors = MockLoadDebtors();
    when(() => loadDebtors())
        .thenAnswer((_) async => Right(List.of(storedPeople)));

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

    getIt
      ..registerFactory<HomeDebtorsBloc>(
        () => HomeDebtorsBloc(loadDebtors: loadDebtors),
      )
      ..registerFactory<NewPersonBloc>(
        () => NewPersonBloc(addDebtor: addDebtor, loadDebtors: loadDebtors),
      )
      ..registerFactory<DebtorBloc>(
        () => DebtorBloc(
          loadDebtorMonetaryRecordHistory: loadHistory,
          removeMonetaryRecordAndUpdateDebtor:
              MockRemoveMonetaryRecordAndUpdateDebtor(),
        ),
      );
  });

  tearDown(() => getIt.reset());

  Future<void> openHome(WidgetTester tester) async {
    // The test font draws every glyph 1em wide, so the quick action labels
    // ("Pagamento") wrap and overflow their fixed-height button. They fit on
    // one line with real fonts; shrink the text so layout errors don't drown
    // out these tests.
    tester.platformDispatcher.textScaleFactorTestValue = 0.75;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(theme: OweMeTheme.light, home: const HomeContainer()),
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

  testWidgets(
    'the "+" next to "Devedores" opens "Nova pessoa", and the new person shows up on Home',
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
    'the empty state\'s "Adicionar devedor" opens "Nova pessoa", and Home then lists the person',
    (tester) async {
      storedPeople = [];
      await openHome(tester);
      expect(find.text('Sem devedores por enquanto'), findsOneWidget);

      await tester.tap(find.text('Adicionar devedor'));
      await tester.pumpAndSettle();
      expect(find.byType(NewPersonSheet), findsOneWidget);

      await addPersonInSheet(tester, 'Júlia');

      expect(find.text('Sem devedores por enquanto'), findsNothing);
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
}
