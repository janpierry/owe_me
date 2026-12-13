import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/money_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/enums/money_sign.dart';
import 'package:owe_me/src/presentation/widgets/home_page/home_person_row.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';
import 'package:owe_me/src/presentation/widgets/shared/person_avatar.dart';

void main() {
  final money = OweMeTheme.light.extension<MoneyColors>()!;
  final neutral = OweMeTheme.light.extension<NeutralColors>()!;
  final accent = OweMeTheme.light.extension<AccentColors>()!;

  Debtor personWith(int cents) => Debtor.create(
    id: 1,
    nickname: 'Ana Paula',
    totalDebt: Money(cents: cents),
  ).asRight();

  Future<void> pumpRow(
    WidgetTester tester,
    Debtor person, {
    VoidCallback? onTap,
    bool highlighted = false,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        home: Scaffold(
          body: Center(
            child: HomePersonRow(
              person: person,
              onTap: onTap ?? () {},
              highlighted: highlighted,
            ),
          ),
        ),
      ),
    );
  }

  /// The row's tint: `acentoFundo` when highlighted, fading to transparent.
  Color? tintOf(WidgetTester tester) {
    final ink = tester.widget<Ink>(
      find.descendant(
        of: find.byType(HomePersonRow),
        matching: find.byType(Ink),
      ),
    );
    return (ink.decoration as BoxDecoration?)?.color;
  }

  MoneyText amountOf(WidgetTester tester) =>
      tester.widget<MoneyText>(find.byType(MoneyText));

  group('HomePersonRow', () {
    testWidgets('shows the avatar and the nickname', (tester) async {
      await pumpRow(tester, personWith(9500));

      expect(find.byType(PersonAvatar), findsOneWidget);
      expect(find.text('Ana Paula'), findsOneWidget);
    });

    testWidgets(
      'with a positive balance, says "te deve" with the amount in green',
      (tester) async {
        await pumpRow(tester, personWith(9500));

        expect(find.text('te deve'), findsOneWidget);
        expect(amountOf(tester).amount, const Money(cents: 9500));
        expect(amountOf(tester).color, money.aFavor);
      },
    );

    testWidgets(
      'with a negative balance, says "você deve" with the amount in orange, without a sign',
      (tester) async {
        await pumpRow(tester, personWith(-8000));

        expect(find.text('você deve'), findsOneWidget);
        expect(amountOf(tester).amount, const Money(cents: -8000));
        expect(amountOf(tester).sign, MoneySign.none);
        expect(amountOf(tester).color, money.contra);
        expect(find.textContaining('80,00'), findsOneWidget);
        expect(find.textContaining('−'), findsNothing);
        expect(find.textContaining('-'), findsNothing);
      },
    );

    testWidgets(
      'with a zero balance, says "quites" with R\$ 0,00 in secondary ink',
      (tester) async {
        await pumpRow(tester, personWith(0));

        expect(find.text('quites'), findsOneWidget);
        expect(amountOf(tester).amount, Money.zero);
        expect(amountOf(tester).color, neutral.tinta2);
      },
    );

    testWidgets('a tap anywhere on the row calls onTap', (tester) async {
      var taps = 0;
      await pumpRow(tester, personWith(9500), onTap: () => taps++);

      await tester.tap(find.text('te deve'));

      expect(taps, 1);
    });

    testWidgets('has no action buttons of its own (#42)', (tester) async {
      await pumpRow(tester, personWith(9500));

      expect(find.byType(IconButton), findsNothing);
    });

    testWidgets('is at least 68 px tall', (tester) async {
      await pumpRow(tester, personWith(9500));

      expect(
        tester.getSize(find.byType(HomePersonRow)).height,
        greaterThanOrEqualTo(68),
      );
    });
  });

  group('the highlight (HomeConfirmado)', () {
    testWidgets('a row that isn\'t highlighted has no tint', (tester) async {
      await pumpRow(tester, personWith(9500));

      expect(tintOf(tester)?.a, 0);
    });

    testWidgets('a highlighted row is tinted with acentoFundo at once', (
      tester,
    ) async {
      await pumpRow(tester, personWith(9500));

      await pumpRow(tester, personWith(12700), highlighted: true);

      expect(tintOf(tester), accent.acentoFundo);
    });

    testWidgets('when the highlight ends, the tint fades out', (tester) async {
      await pumpRow(tester, personWith(9500), highlighted: true);

      await pumpRow(tester, personWith(9500));
      await tester.pump(HomePersonRow.highlightFade ~/ 2);
      final halfway = tintOf(tester)!.a;
      await tester.pumpAndSettle();

      expect(halfway, greaterThan(0));
      expect(halfway, lessThan(accent.acentoFundo.a));
      expect(tintOf(tester)?.a, 0);
    });

    testWidgets('with animations off, a highlighted row has no tint at all', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await pumpRow(tester, personWith(9500), highlighted: true);

      expect(tintOf(tester)?.a, 0);
    });
  });
}
