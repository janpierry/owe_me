import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/app/app.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/money_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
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

  group('Theme', () {
    /// Sets the system's light or dark mode for one test.
    void setSystemBrightness(WidgetTester tester, Brightness brightness) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    }

    testWidgets('follows the system, with a light and a dark theme', (
      tester,
    ) async {
      await pumpApp(tester);

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.system);
      expect(app.theme, same(OweMeTheme.light));
      expect(app.darkTheme, same(OweMeTheme.dark));
    });

    testWidgets('uses the dark tokens when the system is dark', (tester) async {
      setSystemBrightness(tester, Brightness.dark);
      await pumpApp(tester);

      final home = tester.element(find.byType(HomePage));
      expect(Theme.of(home).brightness, Brightness.dark);
      expect(home.neutralColors.papel, OweMePalette.dark.papel);
      expect(home.moneyColors.aFavor, OweMePalette.dark.aFavor);
      expect(home.accentColors.acentoTexto, OweMePalette.dark.acentoTexto);
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor ??
            Theme.of(home).scaffoldBackgroundColor,
        OweMePalette.dark.papel,
      );
    });

    for (final (brightness, icons) in [
      (Brightness.light, Brightness.dark),
      (Brightness.dark, Brightness.light),
    ]) {
      testWidgets(
        'in ${brightness.name} mode, the status and navigation bars get '
        '${icons.name} icons',
        (tester) async {
          setSystemBrightness(tester, brightness);
          await pumpApp(tester);

          final style = SystemChrome.latestStyle!;
          expect(style.statusBarIconBrightness, icons);
          expect(style.systemNavigationBarIconBrightness, icons);
        },
      );
    }

    testWidgets('the style covers the whole app, not only the app bars', (
      tester,
    ) async {
      setSystemBrightness(tester, Brightness.dark);
      await pumpApp(tester);

      // The outermost region spans every screen, so a screen without an app
      // bar (and the navigation bar, at the bottom) gets the style too.
      final outermost = tester
          .widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .first;
      expect(outermost.value, OweMeTheme.dark.appBarTheme.systemOverlayStyle);
      expect(
        tester.getRect(find.byWidget(outermost)),
        Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio,
      );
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
