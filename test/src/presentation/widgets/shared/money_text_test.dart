import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_theme.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/enums/money_sign.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';

void main() {
  // MoneyFormatter separates "R$" from the digits with a no-break space.
  const nbsp = ' ';
  const minus = '−';

  Future<Text> pumpMoneyText(WidgetTester tester, MoneyText moneyText) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: OweMeTheme.light,
        home: Scaffold(body: Center(child: moneyText)),
      ),
    );
    return tester.widget<Text>(find.byType(Text));
  }

  TextSpan rootSpan(Text text) => text.textSpan! as TextSpan;

  List<TextSpan> childSpans(Text text) =>
      rootSpan(text).children!.cast<TextSpan>();

  group('formatting', () {
    testWidgets('formats in pt-BR currency', (tester) async {
      final text = await pumpMoneyText(
        tester,
        const MoneyText(Money(cents: 129500), variant: MoneyTextVariant.row),
      );

      expect(rootSpan(text).toPlainText(), 'R\$${nbsp}1.295,00');
    });

    testWidgets('shows the magnitude of a negative amount', (tester) async {
      final text = await pumpMoneyText(
        tester,
        const MoneyText(Money(cents: -8000), variant: MoneyTextVariant.row),
      );

      expect(rootSpan(text).toPlainText(), 'R\$${nbsp}80,00');
    });

    testWidgets('stays on one line', (tester) async {
      final text = await pumpMoneyText(
        tester,
        const MoneyText(Money(cents: 9500), variant: MoneyTextVariant.row),
      );

      expect(text.maxLines, 1);
      expect(text.softWrap, isFalse);
    });
  });

  group('sign', () {
    testWidgets('shows none by default', (tester) async {
      final text = await pumpMoneyText(
        tester,
        const MoneyText(Money(cents: 4500), variant: MoneyTextVariant.row),
      );

      expect(rootSpan(text).toPlainText(), startsWith('R\$'));
    });

    testWidgets('puts "+" right before "R\$"', (tester) async {
      final text = await pumpMoneyText(
        tester,
        const MoneyText(
          Money(cents: 4500),
          variant: MoneyTextVariant.row,
          sign: MoneySign.plus,
        ),
      );

      expect(rootSpan(text).toPlainText(), '+R\$${nbsp}45,00');
    });

    testWidgets('uses the typographic minus, not a hyphen', (tester) async {
      final text = await pumpMoneyText(
        tester,
        const MoneyText(
          Money(cents: 2000),
          variant: MoneyTextVariant.row,
          sign: MoneySign.minus,
        ),
      );

      expect(rootSpan(text).toPlainText(), '$minus${'R\$'}${nbsp}20,00');
    });
  });

  group('spans', () {
    testWidgets('row and secondary amounts are a single span', (tester) async {
      for (final variant in [
        MoneyTextVariant.row,
        MoneyTextVariant.secondary,
      ]) {
        final text = await pumpMoneyText(
          tester,
          MoneyText(const Money(cents: 9500), variant: variant),
        );

        expect(rootSpan(text).children, isNull);
        expect(
          rootSpan(text).style!.fontSize,
          variant == MoneyTextVariant.row ? 16 : 20,
        );
        expect(rootSpan(text).style!.fontWeight, FontWeight.w600);
      }
    });

    for (final (variant, size) in [
      (MoneyTextVariant.display, 52.0),
      (MoneyTextVariant.total, 48.0),
    ]) {
      testWidgets(
        '${variant.name} sets "R\$" apart at half size and weight 500',
        (tester) async {
          final text = await pumpMoneyText(
            tester,
            MoneyText(const Money(cents: 9500), variant: variant),
          );

          final root = rootSpan(text);
          expect(root.style!.fontSize, size);
          expect(root.style!.fontWeight, FontWeight.w700);
          expect(
            root.style!.fontFeatures,
            contains(const FontFeature.tabularFigures()),
          );

          final [currency, digits] = childSpans(text);
          expect(currency.text, 'R\$$nbsp');
          expect(currency.style!.fontSize, size / 2);
          expect(currency.style!.fontWeight, FontWeight.w500);
          expect(digits.text, '95,00');
          expect(digits.style, isNull, reason: 'digits take the root style');
        },
      );
    }

    testWidgets('a sign on a split amount comes before "R\$"', (tester) async {
      final text = await pumpMoneyText(
        tester,
        const MoneyText(
          Money(cents: 9500),
          variant: MoneyTextVariant.total,
          sign: MoneySign.minus,
        ),
      );

      final [sign, currency, digits] = childSpans(text);
      expect(sign.text, minus);
      expect(sign.style, isNull);
      expect(currency.text, 'R\$$nbsp');
      expect(digits.text, '95,00');
    });
  });

  group('color and style', () {
    testWidgets('applies the given color to the whole amount', (tester) async {
      const green = Color(0xFF15803D);
      final text = await pumpMoneyText(
        tester,
        const MoneyText(
          Money(cents: 9500),
          variant: MoneyTextVariant.display,
          color: green,
        ),
      );

      expect(rootSpan(text).style!.color, green);
    });

    testWidgets('without a color, takes the surrounding text color', (
      tester,
    ) async {
      final text = await pumpMoneyText(
        tester,
        const MoneyText(Money(cents: 9500), variant: MoneyTextVariant.row),
      );

      expect(rootSpan(text).style!.color, isNull);
    });

    testWidgets('merges a one-off style over the variant', (tester) async {
      final text = await pumpMoneyText(
        tester,
        const MoneyText(
          Money(cents: 12700),
          variant: MoneyTextVariant.secondary,
          style: TextStyle(height: 26 / 20, fontWeight: FontWeight.w700),
        ),
      );

      final style = rootSpan(text).style!;
      expect(style.fontSize, 20);
      expect(style.fontWeight, FontWeight.w700);
      expect(style.height, 26 / 20);
      expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
    });
  });
}
