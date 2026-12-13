import 'package:flutter/widgets.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/enums/money_sign.dart';

/// The sizes an amount takes in the design, by role.
enum MoneyTextVariant {
  /// The person's balance: 52 px, "R$" at half size.
  display(OweMeTextStyles.numeroSaldo, OweMeTextStyles.numeroSaldoMoeda),

  /// The Home total and the review's amount: 48 px, "R$" at half size.
  total(OweMeTextStyles.numeroTotal, OweMeTextStyles.numeroTotalMoeda),

  /// A smaller amount next to a total, such as "Você deve" on the Home card:
  /// 20 px.
  secondary(OweMeTextStyles.valorSecundario),

  /// An amount in a list row: 16 px.
  row(OweMeTextStyles.valorLinha);

  final TextStyle style;

  /// Style of the "R$" when it is set apart from the digits, or null when the
  /// amount reads as one piece of text.
  final TextStyle? currencyStyle;

  const MoneyTextVariant(this.style, [this.currencyStyle]);
}

/// An amount in pt-BR currency format ("R$ 1.295,00"), always with tabular
/// figures and on one line.
///
/// It shows the magnitude of [amount]: whether money is in your favor is told
/// by [sign], by [color] and by the words around it, never by a negative
/// number. In the [MoneyTextVariant.display] and [MoneyTextVariant.total]
/// variants the "R$" is a separate span at half the size, weight 500.
class MoneyText extends StatelessWidget {
  final Money amount;
  final MoneyTextVariant variant;
  final MoneySign sign;

  /// Usually `RecordKind.moneyColor` or a `MoneyColors` token. When null, the
  /// text takes the surrounding text color.
  final Color? color;

  /// Merged over the variant's style, for one-off sizes such as the review's
  /// "Agora" and "Depois" amounts. In the split variants it applies to the
  /// digits; the "R$" keeps its size.
  final TextStyle? style;

  const MoneyText(
    this.amount, {
    super.key,
    required this.variant,
    this.sign = MoneySign.none,
    this.color,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = MoneyFormatter.toStringCurrency(
      Money(cents: amount.cents.abs()),
    );
    final textStyle = variant.style.merge(style).copyWith(color: color);
    final currencyStyle = variant.currencyStyle;

    final InlineSpan span;
    if (currencyStyle == null) {
      span = TextSpan(text: '${sign.symbol}$formatted', style: textStyle);
    } else {
      // "R$ " and the digits. The no-break space stays with the "R$", so
      // the gap is drawn at the smaller size.
      final digitsStart = formatted.indexOf(RegExp(r'\d'));
      span = TextSpan(
        style: textStyle,
        children: [
          if (sign != MoneySign.none) TextSpan(text: sign.symbol),
          TextSpan(
            text: formatted.substring(0, digitsStart),
            style: currencyStyle,
          ),
          TextSpan(text: formatted.substring(digitsStart)),
        ],
      );
    }

    return Text.rich(span, maxLines: 1, softWrap: false);
  }
}
