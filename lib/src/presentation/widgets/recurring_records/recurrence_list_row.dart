import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/recurrence_labels.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';

/// A recurrence in "Repetições" (`PessoaRepeticoes`): the kind's icon, the
/// description and the amount, then the rule and when the next record comes
/// ("Próxima: 10 de janeiro · 3 anotadas") or when it ended.
///
/// An active one opens "Editar repetição" ([onTap]) and has a chevron. An
/// ended one can't change: its amount is gray and it has no chevron.
class RecurrenceListRow extends StatelessWidget {
  final RecurringOweRecord recurrence;

  /// Today, to leave out the year of a date in this year.
  final DateTime today;

  /// Null for an ended recurrence.
  final VoidCallback? onTap;

  static const double _iconCircleDiameter = 40;

  /// Past the icon, in line with the text.
  static const double dividerIndent =
      OweMeSpacing.s16 + _iconCircleDiameter + OweMeSpacing.s12;

  const RecurrenceListRow({
    super.key,
    required this.recurrence,
    required this.today,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final kind = RecordKind.fromOweType(recurrence.oweType);
    final isActive = recurrence.isActive;
    final lineStyle = OweMeTextStyles.secundario.copyWith(
      color: neutral.tinta2,
    );

    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 84),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                OweMeSpacing.s16,
                OweMeSpacing.s12,
                onTap == null ? OweMeSpacing.s16 : OweMeSpacing.s8,
                OweMeSpacing.s12,
              ),
              child: Row(
                spacing: OweMeSpacing.s12,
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          spacing: OweMeSpacing.s8,
                          children: [
                            Expanded(
                              child: Text(
                                recurrence.description ?? 'Sem descrição',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: OweMeTextStyles.corpo.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: neutral.tinta,
                                ),
                              ),
                            ),
                            MoneyText(
                              recurrence.amount.value,
                              variant: MoneyTextVariant.row,
                              sign: kind.sign,
                              color: isActive
                                  ? kind.moneyColor(context)
                                  : neutral.tinta2,
                            ),
                          ],
                        ),
                        Text(
                          RecurrenceLabels.listRule(recurrence),
                          style: lineStyle,
                        ),
                        Text(
                          RecurrenceLabels.listStatus(recurrence, today: today),
                          style: lineStyle,
                        ),
                      ],
                    ),
                  ),
                  if (onTap != null)
                    Icon(Icons.chevron_right, size: 20, color: neutral.tinta2),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
