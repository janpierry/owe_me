import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:owe_me/src/app/app.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/money_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/add_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_credits.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_debts.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/remove_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/add_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/edit_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/presentation/blocs/debtor/debtor_bloc.dart';
import 'package:owe_me/src/presentation/blocs/home_debtors/home_debtors_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/description_step/record_description_step_bloc.dart';
import 'package:owe_me/src/presentation/blocs/record_flow/value_step/record_value_step_bloc.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_description_step_setup.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/notifiers/generated_records_notifier.dart';
import 'package:owe_me/src/presentation/pages/debtor_page.dart';
import 'package:owe_me/src/presentation/pages/home_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_description_step_page.dart';
import 'package:owe_me/src/presentation/pages/record_flow/record_value_step_page.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/person_balance_card.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_summary_card.dart';
import 'package:owe_me/src/presentation/widgets/record_flow/record_flow_footer.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';

class MockLoadDebtors extends Mock implements LoadDebtors {}

class MockAddDebtor extends Mock implements AddDebtor {}

class MockLoadDebtorMonetaryRecordHistory extends Mock
    implements LoadDebtorMonetaryRecordHistory {}

class MockLoadDebtorRecurringOweRecords extends Mock
    implements LoadDebtorRecurringOweRecords {}

class MockAddMonetaryRecordAndUpdateDebtor extends Mock
    implements AddMonetaryRecordAndUpdateDebtor {}

class MockEditMonetaryRecordAndUpdateDebtor extends Mock
    implements EditMonetaryRecordAndUpdateDebtor {}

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

const dark = OweMePalette.dark;

/// The light tokens that paint surfaces. None of them belongs on screen in
/// dark mode; `superficie` is also plain white (`Colors.white`).
final lightSurfaces = [
  OweMePalette.light.papel,
  OweMePalette.light.superficie,
  OweMePalette.light.superficie2,
  OweMePalette.light.acentoFundo,
  OweMePalette.light.aFavorFundo,
  OweMePalette.light.contraFundo,
];

/// The color of every background drawn on screen: decorated boxes, colored
/// boxes and Materials (scaffolds, cards, buttons).
List<Color> paintedBackgrounds(WidgetTester tester) {
  final colors = <Color>[];
  for (final object in tester.allRenderObjects) {
    if (object is RenderDecoratedBox) {
      final decoration = object.decoration;
      if (decoration is BoxDecoration && decoration.color != null) {
        colors.add(decoration.color!);
      } else if (decoration is ShapeDecoration && decoration.color != null) {
        colors.add(decoration.color!);
      }
    } else if (object is RenderPhysicalShape) {
      colors.add(object.color);
    } else if (object is RenderPhysicalModel) {
      colors.add(object.color);
    }
  }
  colors.addAll(
    tester.widgetList<ColoredBox>(find.byType(ColoredBox)).map((b) => b.color),
  );
  return colors;
}

/// The screen is drawn on the dark paper, and no light surface is left.
void expectDarkSurfaces(WidgetTester tester) {
  final backgrounds = paintedBackgrounds(tester);
  expect(backgrounds, contains(dark.papel));
  expect(backgrounds, isNot(contains(const Color(0xFFFFFFFF))));
  for (final light in lightSurfaces) {
    expect(backgrounds, isNot(contains(light)));
  }
}

/// The color [MoneyText] draws [cents] with, within [scope].
Color? moneyColor(Finder scope, int cents) {
  final text = find.descendant(
    of: scope,
    matching: find.byWidgetPredicate(
      (widget) => widget is MoneyText && widget.amount.cents.abs() == cents,
    ),
  );
  return (text.evaluate().first.widget as MoneyText).color;
}

void main() {
  final getIt = GetIt.instance;

  final ana = Debtor.create(
    id: 1,
    nickname: 'Ana Paula',
    totalDebt: const Money(cents: 9500),
  ).asRight();
  final marcos = Debtor.create(
    id: 2,
    nickname: 'Marcos',
    totalDebt: const Money(cents: -8000),
  ).asRight();

  final lunch = OweRecord.create(
    id: 1,
    amount: RecordAmount.create(const Money(cents: 9500)).asRight(),
    date: DateTime(2026, 12, 9),
    description: 'Almoço',
    oweType: OweType.debt,
  ).asRight();

  final lunchFavorite = FavoriteDescription.create(
    id: 1,
    description: 'Almoço',
    favoriteType: OweType.debt,
  ).asRight();

  setUpAll(() {
    registerFallbackValue(ana);
  });

  setUp(() {
    final loadDebtors = MockLoadDebtors();
    when(() => loadDebtors()).thenAnswer((_) async => Right([ana, marcos]));

    final loadHistory = MockLoadDebtorMonetaryRecordHistory();
    when(() => loadHistory(any()))
        .thenAnswer((_) async => Right(<MonetaryRecord>[lunch]));

    final loadRecurrences = MockLoadDebtorRecurringOweRecords();
    when(() => loadRecurrences(any())).thenAnswer((_) async => const Right([]));

    final loadFavoriteDebts = MockLoadDebtorFavoriteDebts();
    when(() => loadFavoriteDebts(any()))
        .thenAnswer((_) async => Right([lunchFavorite]));

    getIt
      ..registerSingleton<GeneratedRecordsNotifier>(GeneratedRecordsNotifier())
      ..registerFactory<HomeDebtorsBloc>(
        () => HomeDebtorsBloc(
          loadDebtors: loadDebtors,
          removeMonetaryRecordAndUpdateDebtor:
              MockRemoveMonetaryRecordAndUpdateDebtor(),
        ),
      )
      ..registerFactory<DebtorBloc>(
        () => DebtorBloc(
          loadDebtors: loadDebtors,
          loadDebtorMonetaryRecordHistory: loadHistory,
          loadDebtorRecurringOweRecords: loadRecurrences,
          addMonetaryRecordAndUpdateDebtor:
              MockAddMonetaryRecordAndUpdateDebtor(),
          editMonetaryRecordAndUpdateDebtor:
              MockEditMonetaryRecordAndUpdateDebtor(),
          removeMonetaryRecordAndUpdateDebtor:
              MockRemoveMonetaryRecordAndUpdateDebtor(),
        ),
      )
      ..registerFactoryParam<RecordValueStepBloc, RecordValueStepSetup, void>(
        (setup, _) => RecordValueStepBloc(
          setup: setup,
          loadDebtors: loadDebtors,
          addDebtor: MockAddDebtor(),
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

  /// Starts the app on a phone-sized screen, with the system in dark mode.
  Future<void> openAppInDarkMode(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearPlatformBrightnessTestValue();
    });

    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
  }

  group('With the system in dark mode', () {
    testWidgets('the theme extensions resolve to the dark tokens', (
      tester,
    ) async {
      await openAppInDarkMode(tester);

      final home = tester.element(find.byType(HomePage));
      expect(home.neutralColors.papel, dark.papel);
      expect(home.neutralColors.superficie, dark.superficie);
      expect(home.neutralColors.tinta, dark.tinta);
      expect(home.accentColors.acentoTexto, dark.acentoTexto);
      expect(home.accentColors.sombraAnotar, dark.sombraAnotar);
      expect(home.moneyColors.aFavor, dark.aFavor);
      expect(home.moneyColors.contra, dark.contra);
    });

    testWidgets('Home draws its amounts and surfaces with the dark tokens', (
      tester,
    ) async {
      await openAppInDarkMode(tester);

      final card = find.byType(HomeSummaryCard);
      expect(moneyColor(card, 9500), dark.aFavor);
      expect(moneyColor(card, 8000), dark.contra);
      expect(moneyColor(find.byType(HomePage), 9500), dark.aFavor);
      expect(paintedBackgrounds(tester), contains(dark.superficie));
      expectDarkSurfaces(tester);
    });

    testWidgets('the person page tints the balance card with dark tokens', (
      tester,
    ) async {
      await openAppInDarkMode(tester);

      await tester.tap(find.text('Ana Paula'));
      await tester.pumpAndSettle();

      expect(find.byType(DebtorPage), findsOneWidget);
      final card = find.byType(PersonBalanceCard);
      expect(moneyColor(card, 9500), dark.aFavor);
      expect(paintedBackgrounds(tester), contains(dark.aFavorFundo));
      expectDarkSurfaces(tester);
    });

    testWidgets('the first two steps of a record use the dark tokens', (
      tester,
    ) async {
      await openAppInDarkMode(tester);

      await tester.tap(find.text('Anotar'));
      await tester.pumpAndSettle();
      expect(find.byType(RecordValueStepPage), findsOneWidget);
      final footer = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(RecordFlowFooter),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((footer.decoration as BoxDecoration).color, dark.superficie);
      // "Me deve" starts selected.
      expect(paintedBackgrounds(tester), contains(dark.acentoFundo));
      expectDarkSurfaces(tester);

      await tester.enterText(find.byType(TextField).first, '3200');
      await tester.tap(find.text('Ana Paula'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.byType(RecordDescriptionStepPage), findsOneWidget);
      expectDarkSurfaces(tester);
    });
  });
}
