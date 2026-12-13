import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/failures/debtor_failures.dart';
import 'package:owe_me/src/domain/use_cases/debtor/edit_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/debtor/remove_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/presentation/blocs/edit_person/edit_person_bloc.dart';
import 'package:owe_me/src/presentation/containers/edit_person_sheet_container.dart';
import 'package:owe_me/src/presentation/models/edit_person_result.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/delete_person_dialog.dart';
import 'package:owe_me/src/presentation/widgets/person_sheets/edit_person_sheet.dart';

class MockEditDebtor extends Mock implements EditDebtor {}

class MockRemoveDebtor extends Mock implements RemoveDebtor {}

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockLoadDebtorMonetaryRecordHistory extends Mock
    implements LoadDebtorMonetaryRecordHistory {}

class MockLoadDebtorRecurringOweRecords extends Mock
    implements LoadDebtorRecurringOweRecords {}

void main() {
  final getIt = GetIt.instance;
  // The formatter separates "R$" from the digits with a no-break space.
  const nbsp = ' ';

  final anaPaula = Debtor.create(
    id: 1,
    nickname: 'Ana Paula',
    totalDebt: const Money(cents: 9500),
  ).asRight();
  final bia = Debtor.create(id: 2, nickname: 'Bia').asRight();

  OweRecord lunch(int id) => OweRecord.create(
    id: id,
    amount: RecordAmount.create(const Money(cents: 2500)).asRight(),
    description: 'Almoço',
    date: DateTime(2026, 11, 10),
    oweType: OweType.debt,
  ).asRight();

  RecurringOweRecord streaming() => RecurringOweRecord.startingWith(
    firstRecord: lunch(1),
    debtorId: 1,
    occurrences: null,
  ).asRight();

  late MockEditDebtor editDebtor;
  late MockRemoveDebtor removeDebtor;

  setUpAll(() {
    registerFallbackValue(anaPaula);
  });

  setUp(() {
    editDebtor = MockEditDebtor();
    removeDebtor = MockRemoveDebtor();
    final loadDebtors = MockLoadDebtors();
    final loadHistory = MockLoadDebtorMonetaryRecordHistory();
    final loadRecurrences = MockLoadDebtorRecurringOweRecords();

    when(() => loadDebtors()).thenAnswer((_) async => Right([anaPaula, bia]));
    when(() => loadHistory(any())).thenAnswer(
      (_) async =>
          Right<Failure, List<MonetaryRecord>>([lunch(7), lunch(8), lunch(9)]),
    );
    when(() => loadRecurrences(any())).thenAnswer(
      (_) async =>
          Right<Failure, List<RecurringOweRecord>>([streaming(), streaming()]),
    );
    // Saves the rename, unless another person has the nickname.
    when(() => editDebtor(debtor: any(named: 'debtor')))
        .thenAnswer((invocation) async {
          final person = invocation.namedArguments[#debtor] as Debtor;
          final taken = [anaPaula, bia].any(
            (saved) =>
                saved.id != person.id && saved.hasNickname(person.nickname),
          );
          return taken
              ? const Left(DebtorNicknameAlreadyExistsFailure())
              : const Right(null);
        });
    when(() => removeDebtor(debtor: any(named: 'debtor')))
        .thenAnswer((_) async => const Right(null));

    getIt.registerFactory<EditPersonBloc>(
      () => EditPersonBloc(
        editDebtor: editDebtor,
        removeDebtor: removeDebtor,
        loadDebtors: loadDebtors,
        loadDebtorMonetaryRecordHistory: loadHistory,
        loadDebtorRecurringOweRecords: loadRecurrences,
      ),
    );
  });

  tearDown(() => getIt.reset());

  /// What the sheet closed with, once it closed.
  late EditPersonResult? sheetResult;
  late bool sheetClosed;

  /// Opens Ana Paula's sheet from a button, the way her page does.
  Future<void> openSheet(WidgetTester tester) async {
    sheetClosed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                sheetResult = await EditPersonSheetContainer.show(
                  context,
                  person: anaPaula,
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
    of: find.byType(EditPersonSheet),
    matching: find.byType(TextField),
  );

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(field(), text);
    // Settle, so a message that went away has finished fading out.
    await tester.pumpAndSettle();
  }

  testWidgets(
    'opens with the nickname, "Salvar", and the delete action with what it deletes',
    (tester) async {
      await openSheet(tester);

      expect(find.text('Editar pessoa'), findsOneWidget);
      expect(tester.widget<TextField>(field()).controller!.text, 'Ana Paula');
      expect(find.text('9/50'), findsOneWidget);
      expect(find.text('Salvar'), findsOneWidget);
      expect(find.text('Excluir Ana Paula'), findsOneWidget);
      expect(
        find.text('Apaga também as 3 anotações, as repetições e o saldo.'),
        findsOneWidget,
      );
    },
  );

  group('renaming', () {
    testWidgets('clearing the field shows the required message', (
      tester,
    ) async {
      await openSheet(tester);

      await type(tester, '');

      expect(find.text('Apelido é obrigatório.'), findsOneWidget);
    });

    testWidgets(
      'the keyboard ✓ saves the new nickname and closes with the renamed person',
      (tester) async {
        await openSheet(tester);

        await type(tester, 'Ana');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        final renamed = anaPaula.copyWith(nickname: 'Ana').asRight();
        expect(find.byType(EditPersonSheet), findsNothing);
        expect(sheetResult, isA<PersonRenamed>());
        expect((sheetResult! as PersonRenamed).person, renamed);
        verify(() => editDebtor(debtor: renamed)).called(1);
      },
    );

    testWidgets(
      '"Salvar" with the same nickname closes with nothing and saves nothing',
      (tester) async {
        await openSheet(tester);

        await tester.tap(find.text('Salvar'));
        await tester.pumpAndSettle();

        expect(find.byType(EditPersonSheet), findsNothing);
        expect(sheetClosed, isTrue);
        expect(sheetResult, isNull);
        verifyNever(() => editDebtor(debtor: any(named: 'debtor')));
      },
    );

    testWidgets(
      'a nickname another person has shows the duplicate message and keeps the sheet open',
      (tester) async {
        await openSheet(tester);

        await type(tester, 'bia');
        await tester.tap(find.text('Salvar'));
        await tester.pumpAndSettle();

        expect(
          find.text('Você já tem uma pessoa chamada Bia.'),
          findsOneWidget,
        );
        expect(find.byType(EditPersonSheet), findsOneWidget);
        expect(sheetClosed, isFalse);
      },
    );
  });

  group('deleting', () {
    Future<void> tapDelete(WidgetTester tester) async {
      await tester.tap(find.text('Excluir Ana Paula'));
      await tester.pumpAndSettle();
    }

    testWidgets('the dialog says how many records and which balance go away', (
      tester,
    ) async {
      await openSheet(tester);

      await tapDelete(tester);

      expect(find.byType(DeletePersonDialog), findsOneWidget);
      expect(find.text('Excluir Ana Paula?'), findsOneWidget);
      expect(
        find.text(
          'Também serão apagadas as 3 anotações, as 2 repetições e o saldo de '
          'R\$${nbsp}95,00 a receber. Não dá para desfazer.',
        ),
        findsOneWidget,
      );
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Excluir'), findsOneWidget);
    });

    testWidgets(
      '"Excluir" deletes the person and closes the sheet with PersonDeleted',
      (tester) async {
        await openSheet(tester);
        await tapDelete(tester);

        await tester.tap(find.text('Excluir'));
        await tester.pumpAndSettle();

        expect(find.byType(DeletePersonDialog), findsNothing);
        expect(find.byType(EditPersonSheet), findsNothing);
        expect(sheetResult, isA<PersonDeleted>());
        verify(() => removeDebtor(debtor: anaPaula)).called(1);
      },
    );

    testWidgets('"Cancelar" closes the dialog and deletes nothing', (
      tester,
    ) async {
      await openSheet(tester);
      await tapDelete(tester);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.byType(DeletePersonDialog), findsNothing);
      expect(find.byType(EditPersonSheet), findsOneWidget);
      verifyNever(() => removeDebtor(debtor: any(named: 'debtor')));
    });

    testWidgets('a failed delete says so and keeps the sheet open', (
      tester,
    ) async {
      when(() => removeDebtor(debtor: any(named: 'debtor')))
          .thenAnswer((_) async => const Left(DefaultFailure('disk full')));
      await openSheet(tester);
      await tapDelete(tester);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      expect(
        find.text('Não foi possível excluir. Tente de novo.'),
        findsOneWidget,
      );
      expect(find.byType(EditPersonSheet), findsOneWidget);
      expect(sheetClosed, isFalse);
    });
  });
}
