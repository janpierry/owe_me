import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/money_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/home_summary.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_summary_card.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';

void main() {
  final money = OweMeTheme.light.extension<MoneyColors>()!;
  final neutral = OweMeTheme.light.extension<NeutralColors>()!;

  const mixed = HomeSummary(
    owedToMe: Money(cents: 129500),
    peopleWhoOweMe: 2,
    iOwe: Money(cents: 8000),
    peopleIOwe: 1,
  );

  Future<void> pumpCard(
    WidgetTester tester,
    HomeSummary summary, {
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        home: MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale,
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: HomeSummaryCard(summary: summary),
            ),
          ),
        ),
      ),
    );
  }

  MoneyText amountOf(WidgetTester tester, MoneyTextVariant variant) => tester
      .widgetList<MoneyText>(find.byType(MoneyText))
      .singleWhere((text) => text.variant == variant);

  group('HomeSummaryCard', () {
    testWidgets(
      'shows "Te devem" with its total in green and its people, and "Você deve" with its total in orange and its people',
      (tester) async {
        await pumpCard(tester, mixed);

        expect(find.text('Te devem'), findsOneWidget);
        expect(find.text('2 pessoas'), findsOneWidget);
        expect(find.text('Você deve'), findsOneWidget);
        expect(find.text('1 pessoa'), findsOneWidget);

        final owedToMe = amountOf(tester, MoneyTextVariant.total);
        expect(owedToMe.amount, const Money(cents: 129500));
        expect(owedToMe.color, money.aFavor);

        final iOwe = amountOf(tester, MoneyTextVariant.secondary);
        expect(iOwe.amount, const Money(cents: 8000));
        expect(iOwe.color, money.contra);
      },
    );

    testWidgets(
      'keeps a side with nothing owed, at R\$ 0,00 in secondary ink with "nenhuma pessoa"',
      (tester) async {
        await pumpCard(
          tester,
          const HomeSummary(
            owedToMe: Money(cents: 9500),
            peopleWhoOweMe: 1,
            iOwe: Money.zero,
            peopleIOwe: 0,
          ),
        );

        expect(find.text('Você deve'), findsOneWidget);
        expect(find.text('nenhuma pessoa'), findsOneWidget);
        final iOwe = amountOf(tester, MoneyTextVariant.secondary);
        expect(iOwe.amount, Money.zero);
        expect(iOwe.color, neutral.tinta2);
        expect(amountOf(tester, MoneyTextVariant.total).color, money.aFavor);
      },
    );

    testWidgets(
      'shows "Te devem" at zero in secondary ink when nobody owes you',
      (tester) async {
        await pumpCard(
          tester,
          const HomeSummary(
            owedToMe: Money.zero,
            peopleWhoOweMe: 0,
            iOwe: Money(cents: 8000),
            peopleIOwe: 1,
          ),
        );

        final owedToMe = amountOf(tester, MoneyTextVariant.total);
        expect(owedToMe.amount, Money.zero);
        expect(owedToMe.color, neutral.tinta2);
        expect(
          amountOf(tester, MoneyTextVariant.secondary).color,
          money.contra,
        );
      },
    );

    testWidgets('has the fixed height of the design', (tester) async {
      await pumpCard(tester, mixed);

      expect(tester.getSize(find.byType(HomeSummaryCard)).height, 208);
    });

    for (final textScale in [1.0, 1.3]) {
      testWidgets(
        'fits a huge total in its fixed height at text scale $textScale',
        (tester) async {
          await pumpCard(
            tester,
            const HomeSummary(
              owedToMe: Money.max,
              peopleWhoOweMe: 12,
              iOwe: Money.max,
              peopleIOwe: 3,
            ),
            textScale: textScale,
          );

          expect(tester.takeException(), isNull);
          expect(tester.getSize(find.byType(HomeSummaryCard)).height, 208);
        },
      );
    }
  });

  group('HomeSummaryCard.peopleCount', () {
    test('says "nenhuma pessoa", "1 pessoa" and "N pessoas"', () {
      expect(HomeSummaryCard.peopleCount(0), 'nenhuma pessoa');
      expect(HomeSummaryCard.peopleCount(1), '1 pessoa');
      expect(HomeSummaryCard.peopleCount(2), '2 pessoas');
      expect(HomeSummaryCard.peopleCount(15), '15 pessoas');
    });
  });
}
