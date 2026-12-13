import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/app/app.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/presentation/blocs/home_debtors/home_debtors_bloc.dart';
import 'package:owe_me/src/presentation/notifiers/generated_records_notifier.dart';
import 'package:owe_me/src/presentation/pages/home_page.dart';

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockRemoveMonetaryRecordAndUpdateDebtor extends Mock
    implements RemoveMonetaryRecordAndUpdateDebtor {}

void main() {
  final getIt = GetIt.instance;
  late GeneratedRecordsNotifier generatedRecords;

  setUp(() {
    final loadDebtors = MockLoadDebtors();
    when(() => loadDebtors()).thenAnswer((_) async => const Right([]));
    generatedRecords = GeneratedRecordsNotifier();

    getIt
      ..registerFactory<HomeDebtorsBloc>(
        () => HomeDebtorsBloc(
          loadDebtors: loadDebtors,
          removeMonetaryRecordAndUpdateDebtor:
              MockRemoveMonetaryRecordAndUpdateDebtor(),
        ),
      )
      ..registerSingleton<GeneratedRecordsNotifier>(generatedRecords);
  });

  tearDown(() => getIt.reset());

  /// Starts the app on an empty Home.
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
  }

  group('App localization', () {
    testWidgets('runs in pt-BR', (tester) async {
      await pumpApp(tester);

      expect(
        Localizations.localeOf(tester.element(find.byType(HomePage))),
        const Locale('pt', 'BR'),
      );
    });

    testWidgets('shows the date picker in pt-BR', (tester) async {
      await pumpApp(tester);

      // Opens the picker from the app's own navigator, as the review's
      // "Outra data" does, so it inherits the localizations the app's
      // MaterialApp sets up.
      showDatePicker(
        context: tester.element(find.byType(HomePage)),
        initialDate: DateTime(2026, 12, 13),
        firstDate: DateTime(2000),
        lastDate: DateTime(2026, 12, 13),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selecione a data'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Select date'), findsNothing);
      expect(find.text('Cancel'), findsNothing);
    });
  });

  group('Recurring records created on start or resume', () {
    testWidgets('a snackbar says how many were created', (tester) async {
      await pumpApp(tester);

      generatedRecords.notify(3);
      // The event arrives, then the snackbar is built.
      await tester.pump();
      await tester.pump();

      expect(find.text('3 anotações repetidas foram criadas'), findsOneWidget);
    });

    testWidgets('one record is told in the singular', (tester) async {
      await pumpApp(tester);

      generatedRecords.notify(1);
      await tester.pump();
      await tester.pump();

      expect(find.text('1 anotação repetida foi criada'), findsOneWidget);
    });
  });
}
