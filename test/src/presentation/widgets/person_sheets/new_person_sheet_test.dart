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
import 'package:owe_me/src/domain/use_cases/monetary_record/add_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/edit_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/notifiers/generated_records_notifier.dart';
import 'package:owe_me/src/presentation/blocs/debtor/debtor_bloc.dart';
import 'package:owe_me/src/presentation/blocs/new_person/new_person_bloc.dart';
import 'package:owe_me/src/presentation/containers/new_person_sheet_container.dart';
import 'package:owe_me/src/presentation/pages/debtor_page.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/new_person_sheet.dart';

class MockAddDebtor extends Mock implements AddDebtor {}

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockLoadDebtorRecurringOweRecords extends Mock
    implements LoadDebtorRecurringOweRecords {}

class MockLoadDebtorMonetaryRecordHistory extends Mock
    implements LoadDebtorMonetaryRecordHistory {}

class MockRemoveMonetaryRecordAndUpdateDebtor extends Mock
    implements RemoveMonetaryRecordAndUpdateDebtor {}

/// A person with no recurrences.
MockLoadDebtorRecurringOweRecords loadNoRecurrences() {
  final load = MockLoadDebtorRecurringOweRecords();
  when(() => load(any())).thenAnswer((_) async => const Right([]));
  return load;
}

class MockAddMonetaryRecordAndUpdateDebtor extends Mock
    implements AddMonetaryRecordAndUpdateDebtor {}

class MockEditMonetaryRecordAndUpdateDebtor extends Mock
    implements EditMonetaryRecordAndUpdateDebtor {}

void main() {
  final getIt = GetIt.instance;
  late GeneratedRecordsNotifier generatedRecords;

  final anaPaula = Debtor.create(
    id: 1,
    nickname: 'Ana Paula',
    totalDebt: const Money(cents: 9500),
  ).asRight();

  late MockAddDebtor addDebtor;

  setUpAll(() {
    registerFallbackValue(anaPaula);
  });

  setUp(() {
    addDebtor = MockAddDebtor();
    final loadDebtors = MockLoadDebtors();
    final loadHistory = MockLoadDebtorMonetaryRecordHistory();

    when(() => loadDebtors()).thenAnswer((_) async => Right([anaPaula]));
    when(() => loadHistory(any()))
        .thenAnswer((_) async => const Right(<MonetaryRecord>[]));
    // Stands in for the debtors table, which holds Ana Paula.
    when(() => addDebtor(debtor: any(named: 'debtor')))
        .thenAnswer((invocation) async {
          final person = invocation.namedArguments[#debtor] as Debtor;
          if (anaPaula.hasNickname(person.nickname)) {
            return const Left(DebtorNicknameAlreadyExistsFailure());
          }
          return Right(person.copyWith(id: 2).asRight());
        });

    generatedRecords = GeneratedRecordsNotifier();
    getIt
      ..registerSingleton<GeneratedRecordsNotifier>(generatedRecords)
      ..registerFactory<NewPersonBloc>(
        () => NewPersonBloc(addDebtor: addDebtor, loadDebtors: loadDebtors),
      )
      // "Abrir <apelido>" opens the person's page.
      ..registerFactory<DebtorBloc>(
        () => DebtorBloc(
          loadDebtors: loadDebtors,
          loadDebtorMonetaryRecordHistory: loadHistory,
          loadDebtorRecurringOweRecords: loadNoRecurrences(),
          addMonetaryRecordAndUpdateDebtor:
              MockAddMonetaryRecordAndUpdateDebtor(),
          editMonetaryRecordAndUpdateDebtor:
              MockEditMonetaryRecordAndUpdateDebtor(),
          removeMonetaryRecordAndUpdateDebtor:
              MockRemoveMonetaryRecordAndUpdateDebtor(),
        ),
      );
  });

  tearDown(() => getIt.reset());

  /// What the sheet closed with, once it closed.
  late Debtor? sheetResult;
  late bool sheetClosed;

  /// Opens the sheet from a button, the way Home does, or the way the record
  /// flow's first step does with [onDuplicate] set to "use".
  Future<void> openSheet(
    WidgetTester tester, {
    NewPersonDuplicateAction onDuplicate = NewPersonDuplicateAction.open,
  }) async {
    sheetClosed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                sheetResult = await NewPersonSheetContainer.show(
                  context,
                  onDuplicate: onDuplicate,
                );
                sheetClosed = true;
              },
              child: const Text('Abrir folha'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir folha'));
    await tester.pumpAndSettle();
  }

  Finder field() => find.descendant(
    of: find.byType(NewPersonSheet),
    matching: find.byType(TextField),
  );

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(field(), text);
    // Settle, so a message that went away has finished fading out.
    await tester.pumpAndSettle();
  }

  testWidgets(
    'opens with the nickname field in focus, its hint, helper and counter',
    (tester) async {
      await openSheet(tester);

      expect(find.text('Nova pessoa'), findsOneWidget);
      expect(find.text('Apelido'), findsOneWidget);
      expect(find.text('Ex.: Ana, Tio Carlos'), findsOneWidget);
      expect(
        find.text('Como você chama essa pessoa no dia a dia'),
        findsOneWidget,
      );
      expect(find.text('0/50'), findsOneWidget);
      expect(find.text('Adicionar'), findsOneWidget);
      expect(tester.widget<TextField>(field()).focusNode?.hasFocus, isTrue);
    },
  );

  testWidgets('the keyboard action is done', (tester) async {
    await openSheet(tester);

    expect(
      tester.widget<TextField>(field()).textInputAction,
      TextInputAction.done,
    );
  });

  group('live validation', () {
    testWidgets(
      'clearing the field shows the required message, and typing hides it',
      (tester) async {
        await openSheet(tester);

        await type(tester, 'J');
        await type(tester, '');
        expect(find.text('Apelido é obrigatório.'), findsOneWidget);

        await type(tester, 'Jú');
        expect(find.text('Apelido é obrigatório.'), findsNothing);
        expect(find.text('2/50'), findsOneWidget);
      },
    );

    testWidgets(
      '"Adicionar" with an empty field shows the message and saves nothing',
      (tester) async {
        await openSheet(tester);

        await tester.tap(find.text('Adicionar'));
        await tester.pumpAndSettle();

        expect(find.text('Apelido é obrigatório.'), findsOneWidget);
        expect(find.byType(NewPersonSheet), findsOneWidget);
        verifyNever(() => addDebtor(debtor: any(named: 'debtor')));
      },
    );
  });

  group('adding', () {
    testWidgets('the keyboard ✓ saves the person and closes with them', (
      tester,
    ) async {
      await openSheet(tester);

      await type(tester, 'Júlia');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.byType(NewPersonSheet), findsNothing);
      expect(sheetClosed, isTrue);
      expect(sheetResult, Debtor.create(id: 2, nickname: 'Júlia').asRight());
    });

    testWidgets('"Adicionar" saves the person and closes with them', (
      tester,
    ) async {
      await openSheet(tester);

      await type(tester, 'Júlia');
      await tester.tap(find.text('Adicionar'));
      await tester.pumpAndSettle();

      expect(find.byType(NewPersonSheet), findsNothing);
      expect(sheetResult, Debtor.create(id: 2, nickname: 'Júlia').asRight());
    });

    testWidgets('the close button closes with nothing and saves nothing', (
      tester,
    ) async {
      await openSheet(tester);

      await type(tester, 'Júlia');
      await tester.tap(find.byTooltip('Fechar'));
      await tester.pumpAndSettle();

      expect(find.byType(NewPersonSheet), findsNothing);
      expect(sheetClosed, isTrue);
      expect(sheetResult, isNull);
      verifyNever(() => addDebtor(debtor: any(named: 'debtor')));
    });
  });

  group('duplicate nickname', () {
    /// Types Ana Paula's nickname in lower case and taps "Adicionar".
    Future<void> addAnaPaulaAgain(WidgetTester tester) async {
      await type(tester, 'ana paula');
      await tester.tap(find.text('Adicionar'));
      await tester.pumpAndSettle();
    }

    testWidgets('shows who has the nickname and offers to open them', (
      tester,
    ) async {
      await openSheet(tester);

      await addAnaPaulaAgain(tester);

      expect(
        find.text('Você já tem uma pessoa chamada Ana Paula.'),
        findsOneWidget,
      );
      expect(find.text('Abrir Ana Paula'), findsOneWidget);
      expect(find.text('Usar outro apelido'), findsOneWidget);
      expect(find.text('Adicionar'), findsNothing);
      expect(find.byType(NewPersonSheet), findsOneWidget);
    });

    testWidgets('"Abrir Ana Paula" closes the sheet and opens her page', (
      tester,
    ) async {
      await openSheet(tester);
      await addAnaPaulaAgain(tester);

      await tester.tap(find.text('Abrir Ana Paula'));
      await tester.pumpAndSettle();

      expect(find.byType(NewPersonSheet), findsNothing);
      expect(sheetClosed, isTrue);
      expect(sheetResult, isNull);
      final page = tester.widget<DebtorPage>(find.byType(DebtorPage));
      expect(page.debtor, anaPaula);
    });

    testWidgets(
      '"Usar outro apelido" goes back to "Adicionar" with the nickname selected',
      (tester) async {
        await openSheet(tester);
        await addAnaPaulaAgain(tester);

        await tester.tap(find.text('Usar outro apelido'));
        await tester.pumpAndSettle();

        expect(find.text('Adicionar'), findsOneWidget);
        expect(
          find.text('Você já tem uma pessoa chamada Ana Paula.'),
          findsNothing,
        );
        final controller = tester.widget<TextField>(field()).controller!;
        expect(controller.text, 'ana paula');
        expect(
          controller.selection,
          const TextSelection(baseOffset: 0, extentOffset: 9),
        );
      },
    );

    testWidgets('typing after a duplicate clears the message', (tester) async {
      await openSheet(tester);
      await addAnaPaulaAgain(tester);

      await type(tester, 'ana paula s');

      expect(
        find.text('Você já tem uma pessoa chamada Ana Paula.'),
        findsNothing,
      );
      expect(find.text('Adicionar'), findsOneWidget);
    });

    group('from the record flow\'s first step', () {
      testWidgets('offers "Usar Ana Paula" instead of opening her page', (
        tester,
      ) async {
        await openSheet(tester, onDuplicate: NewPersonDuplicateAction.use);

        await addAnaPaulaAgain(tester);

        expect(find.text('Usar Ana Paula'), findsOneWidget);
        expect(find.text('Abrir Ana Paula'), findsNothing);
        expect(find.text('Usar outro apelido'), findsOneWidget);
      });

      testWidgets(
        '"Usar Ana Paula" closes the sheet with her, without opening her page',
        (tester) async {
          await openSheet(tester, onDuplicate: NewPersonDuplicateAction.use);
          await addAnaPaulaAgain(tester);

          await tester.tap(find.text('Usar Ana Paula'));
          await tester.pumpAndSettle();

          expect(find.byType(NewPersonSheet), findsNothing);
          expect(find.byType(DebtorPage), findsNothing);
          expect(sheetClosed, isTrue);
          expect(sheetResult, anaPaula);
        },
      );
    });
  });
}
