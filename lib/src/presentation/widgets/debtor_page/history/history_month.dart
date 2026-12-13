import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/enums/money_sign.dart';
import 'package:owe_me/src/presentation/models/history/history_item.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/history/history_labels.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';

/// The header of an open month: its name and number of records on the left,
/// "+R$ 95,00 · anotado no mês" on the right (`docs/design/proposta.md`
/// §4.4, "Cabeçalho de mês").
///
/// An older month the user expanded also shows ▴, and tapping the header
/// collapses it again ([onCollapse]).
class HistoryMonthHeader extends StatelessWidget {
  final MonthSummary summary;

  /// Collapses the month; null for the current and previous months, which
  /// always stay open.
  final VoidCallback? onCollapse;

  const HistoryMonthHeader({super.key, required this.summary, this.onCollapse});

  @override
  Widget build(BuildContext context) {
    final onCollapse = this.onCollapse;
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OweMeSpacing.screenMargin,
      ),
      child: _MonthSummaryRow(
        summary: summary,
        crossAxisAlignment: CrossAxisAlignment.end,
        trailing: onCollapse == null ? null : Icons.expand_less,
      ),
    );
    if (onCollapse == null) return content;

    return MergeSemantics(
      child: Semantics(
        expanded: true,
        onTapHint: 'Recolher',
        child: InkWell(onTap: onCollapse, child: content),
      ),
    );
  }
}

/// An older month folded into one tappable card of 72 px, with ▾; tapping
/// it shows the month's records (`docs/design/proposta.md` §4.4).
class HistoryCollapsedMonth extends StatelessWidget {
  final MonthSummary summary;
  final VoidCallback onExpand;

  const HistoryCollapsedMonth({
    super.key,
    required this.summary,
    required this.onExpand,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: OweMeSpacing.screenMargin,
      ),
      child: Semantics(
        button: true,
        expanded: false,
        label: HistoryLabels.expandMonth(summary),
        excludeSemantics: true,
        child: Material(
          color: neutral.superficie,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: OweMeRadii.listBorder,
            side: BorderSide(color: neutral.fio),
          ),
          child: InkWell(
            onTap: onExpand,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  OweMeSpacing.s16,
                  OweMeSpacing.s12,
                  OweMeSpacing.s12,
                  OweMeSpacing.s12,
                ),
                child: _MonthSummaryRow(
                  summary: summary,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  trailing: Icons.expand_more,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The month and its count on the left; what was noted in it, with its
/// sign, on the right; then an optional chevron.
class _MonthSummaryRow extends StatelessWidget {
  final MonthSummary summary;
  final CrossAxisAlignment crossAxisAlignment;
  final IconData? trailing;

  const _MonthSummaryRow({
    required this.summary,
    required this.crossAxisAlignment,
    this.trailing,
  });

  static MoneySign _signOf(Money amount) {
    if (amount > Money.zero) return MoneySign.plus;
    if (amount < Money.zero) return MoneySign.minus;
    return MoneySign.none;
  }

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final secondary = OweMeTextStyles.secundario.copyWith(
      color: neutral.tinta2,
    );
    final trailing = this.trailing;

    return Row(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  HistoryLabels.month(summary),
                  style: OweMeTextStyles.tituloSecao.copyWith(
                    color: neutral.tinta,
                  ),
                ),
              ),
              Text(
                HistoryLabels.recordCount(summary.recordCount),
                style: secondary,
              ),
            ],
          ),
        ),
        const SizedBox(width: OweMeSpacing.s12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            MoneyText(
              summary.notedInMonth,
              variant: MoneyTextVariant.row,
              sign: _signOf(summary.notedInMonth),
              color: neutral.tinta,
            ),
            Text('anotado no mês', style: secondary),
          ],
        ),
        if (trailing != null) ...[
          const SizedBox(width: OweMeSpacing.s12),
          Icon(trailing, color: neutral.tinta2),
        ],
      ],
    );
  }
}
