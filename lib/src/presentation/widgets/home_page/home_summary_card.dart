import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/money_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/home_summary.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';

/// The Home's main card: "Te devem" with the large total in green, and under
/// it "Você deve" in orange (`docs/design/proposta.md` §3.6 and §4.4).
///
/// It has a fixed [height] and nothing tappable inside, so it can become one
/// page of a `PageView` later. A side with nothing owed shows R$ 0,00 in
/// secondary ink, as a settled person's row does.
class HomeSummaryCard extends StatelessWidget {
  final HomeSummary summary;

  /// The card's height in the design, kept whatever the content.
  static const double height = 208;

  const HomeSummaryCard({super.key, required this.summary});

  /// "Você deve": 15 / 20, weight 600, one step above the counts. Not in the
  /// proposal's token table; the artboard draws it this way.
  static final TextStyle _iOweLabelStyle = OweMeTextStyles.rotulo.copyWith(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
  );

  /// "1 pessoa", "2 pessoas", or "nenhuma pessoa".
  static String peopleCount(int count) => switch (count) {
    0 => 'nenhuma pessoa',
    1 => '1 pessoa',
    _ => '$count pessoas',
  };

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final money = context.moneyColors;

    Color colorOf(Money amount, Color whenOwed) =>
        amount > Money.zero ? whenOwed : neutral.tinta2;

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Te devem',
          style: OweMeTextStyles.rotulo.copyWith(
            fontWeight: FontWeight.w600,
            color: neutral.tinta2,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: MoneyText(
            summary.owedToMe,
            variant: MoneyTextVariant.total,
            color: colorOf(summary.owedToMe, money.aFavor),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          peopleCount(summary.peopleWhoOweMe),
          style: OweMeTextStyles.secundario.copyWith(color: neutral.tinta2),
        ),
        const SizedBox(height: OweMeSpacing.s16),
        const Divider(),
        const SizedBox(height: OweMeSpacing.s16),
        Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Você deve',
                  style: _iOweLabelStyle.copyWith(color: neutral.tinta),
                ),
                Text(
                  peopleCount(summary.peopleIOwe),
                  style: OweMeTextStyles.secundario.copyWith(
                    color: neutral.tinta2,
                  ),
                ),
              ],
            ),
            const SizedBox(width: OweMeSpacing.s12),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: MoneyText(
                  summary.iOwe,
                  variant: MoneyTextVariant.secondary,
                  color: colorOf(summary.iOwe, money.contra),
                ),
              ),
            ),
          ],
        ),
      ],
    );

    return Container(
      height: height,
      padding: const EdgeInsets.all(OweMeSpacing.s20),
      decoration: BoxDecoration(
        color: neutral.superficie,
        border: Border.all(color: neutral.fio),
        borderRadius: OweMeRadii.cardBorder,
      ),
      // The height is fixed, so with a large system font the content shrinks
      // as a whole to fit, instead of overflowing.
      child: LayoutBuilder(
        builder: (context, constraints) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.topStart,
          child: SizedBox(width: constraints.maxWidth, child: content),
        ),
      ),
    );
  }
}
