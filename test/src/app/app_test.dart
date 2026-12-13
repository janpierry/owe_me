import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/app/app.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/presentation/blocs/home_debtors/home_debtors_bloc.dart';
import 'package:owe_me/src/presentation/pages/home_page.dart';
import 'package:owe_me/src/presentation/widgets/shared/owe_me_date_picker.dart';

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockAddDebtor extends Mock implements AddDebtor {}

void main() {
  final getIt = GetIt.instance;

  setUp(() {
    final loadDebtors = MockLoadDebtors();
    when(() => loadDebtors()).thenAnswer((_) async => const Right([]));

    getIt.registerFactory<HomeDebtorsBloc>(
      () =>
          HomeDebtorsBloc(loadDebtors: loadDebtors, addDebtor: MockAddDebtor()),
    );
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

      // Pushes the date field onto the app's own navigator, so the picker
      // inherits the localizations the app's MaterialApp sets up.
      Navigator.of(tester.element(find.byType(HomePage))).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: OweMeDatePicker()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Selecione uma data'), findsOneWidget);

      await tester.tap(find.byType(OweMeDatePicker));
      await tester.pumpAndSettle();

      expect(find.text('Selecione a data'), findsOneWidget);
      expect(find.text('Cancelar'), findsOneWidget);
      expect(find.text('Select date'), findsNothing);
      expect(find.text('Cancel'), findsNothing);
    });
  });
}
