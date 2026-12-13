import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';
import 'package:owe_me/src/presentation/widgets/shared/person_avatar.dart';

/// The first row of the review's card: the person's avatar and nickname, the
/// type with its arrow, and the amount, large and in the type's color
/// (`AnotarResumo`).
///
/// The whole row is one tap target, which goes back to the first step to
/// change any of them.
class RecordReviewValueRow extends StatelessWidget {
  final String nickname;
  final RecordKind kind;
  final Money amount;

  /// A line under the amount: "Antes: R\$ 45,00" when an edit changed it
  /// (`EditarRegistro`), "Saldo inteiro" when a payment settles the balance
  /// (`AnotarResumoPagou`).
  final String? note;

  final VoidCallback onTap;

  const RecordReviewValueRow({
    super.key,
    required this.nickname,
    required this.kind,
    required this.amount,
    required this.onTap,
    this.note,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final note = this.note;
    return MergeSemantics(
      child: Semantics(
        button: true,
        hint: 'Alterar pessoa, tipo ou valor',
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              OweMeSpacing.screenMargin,
              OweMeSpacing.s16,
              OweMeSpacing.s16,
              OweMeSpacing.s16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PersonAvatar(nickname: nickname),
                    const SizedBox(width: OweMeSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: OweMeTextStyles.corpo.copyWith(
                              fontWeight: FontWeight.w600,
                              color: neutral.tinta,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(
                                kind.icon,
                                size: 16,
                                color: kind.iconColor(context),
                              ),
                              const SizedBox(width: OweMeSpacing.s4),
                              Text(
                                kind.label,
                                style: OweMeTextStyles.secundario.copyWith(
                                  color: neutral.tinta2,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, size: 20, color: neutral.tinta2),
                  ],
                ),
                const SizedBox(height: OweMeSpacing.s12),
                // A huge amount shrinks to fit (`docs/design/proposta.md`
                // §5, "Detalhes gerais").
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: MoneyText(
                    amount,
                    variant: MoneyTextVariant.total,
                    color: kind.moneyColor(context),
                  ),
                ),
                if (note != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    note,
                    style: OweMeTextStyles.secundario.copyWith(
                      color: neutral.tinta2,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
