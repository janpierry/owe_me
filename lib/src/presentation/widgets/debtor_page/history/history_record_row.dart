import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/widgets/debtor_page/history/history_labels.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';

/// A record in the person's history (`PessoaHistorico`): the kind's icon in
/// its tinted circle, the title, the day and type, and the amount with its
/// sign: + for "Me deve", − for "Eu devo" and "Me pagou"
/// (`docs/design/proposta.md` §4.4, "Linha de anotação").
///
/// Tapping opens the record to edit it; a long press asks to remove it.
class HistoryRecordRow extends StatelessWidget {
  final MonetaryRecord record;

  /// Today, for "Hoje".
  final DateTime now;

  final VoidCallback onTap;
  final VoidCallback onLongPress;

  /// Rounds the ink of a pressed row at the corners of its card.
  final BorderRadius? borderRadius;

  static const double _iconCircleDiameter = 40;

  /// Where the divider between rows starts: past the icon, in line with the
  /// title.
  static const double dividerIndent =
      OweMeSpacing.s16 + _iconCircleDiameter + OweMeSpacing.s12;

  const HistoryRecordRow({
    super.key,
    required this.record,
    required this.now,
    required this.onTap,
    required this.onLongPress,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final kind = RecordKind.fromRecord(record);

    // One node for screen readers: "Almoço, Qua, 9 · Me deve, +R$ 32,00".
    return MergeSemantics(
      child: Semantics(
        onTapHint: 'Editar',
        onLongPressHint: 'Excluir',
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: borderRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: OweMeSpacing.s16,
                vertical: 10,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) => Row(
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: _iconCircleDiameter,
                        height: _iconCircleDiameter,
                        decoration: BoxDecoration(
                          color: kind.iconBackgroundColor(context),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          kind.icon,
                          size: 20,
                          color: kind.iconColor(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: OweMeSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            HistoryLabels.recordTitle(record),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: OweMeTextStyles.corpo.copyWith(
                              color: neutral.tinta,
                            ),
                          ),
                          Text(
                            HistoryLabels.recordSubtitle(record, now: now),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: OweMeTextStyles.secundario.copyWith(
                              color: neutral.tinta2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: OweMeSpacing.s12),
                    // A huge amount shrinks past half the row instead of
                    // pushing the title out (§5, "Detalhes gerais").
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: constraints.maxWidth / 2,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: MoneyText(
                          record.amount.value,
                          variant: MoneyTextVariant.row,
                          sign: kind.sign,
                          color: kind.moneyColor(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
