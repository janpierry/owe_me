import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/enums/balance_standing.dart';
import 'package:owe_me/src/presentation/models/record_flow/balance_preview.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';

/// "Saldo com Ana Paula": the person's balance now and after saving, side by
/// side, under the review's card (`AnotarResumo`, `AnotarResumoPagou`).
///
/// Each side says where the balance stands, as the Home rows do: "te deve"
/// in green, "você deve" in orange, or "Quites, ninguém deve nada". "Depois"
/// is the larger of the two.
///
/// A repeating record adds a [note] under a line: ↻ and what comes next
/// ("Depois, mais R\$ 289,90 todo dia 12, …", `AnotarResumoRepete`).
class RecordBalancePreviewPanel extends StatelessWidget {
  final String nickname;
  final BalancePreview preview;
  final String? note;

  const RecordBalancePreviewPanel({
    super.key,
    required this.nickname,
    required this.preview,
    this.note,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: neutral.superficie,
          borderRadius: OweMeRadii.listBorder,
          border: Border.all(color: neutral.fio),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OweMeSpacing.s16,
            vertical: 14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Saldo com $nickname',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: OweMeTextStyles.secundario.copyWith(
                  fontWeight: FontWeight.w600,
                  color: neutral.tinta2,
                ),
              ),
              const SizedBox(height: OweMeSpacing.s8),
              Row(
                children: [
                  Expanded(
                    child: _BalanceSide(
                      label: 'Agora',
                      balance: preview.now,
                      amountStyle: OweMeTextStyles.valorLinha.copyWith(
                        fontSize: 17,
                        height: 24 / 17,
                      ),
                    ),
                  ),
                  const SizedBox(width: OweMeSpacing.s12),
                  ExcludeSemantics(
                    child: Icon(
                      Icons.arrow_forward,
                      size: 20,
                      color: neutral.tinta2,
                    ),
                  ),
                  const SizedBox(width: OweMeSpacing.s12),
                  Expanded(
                    child: _BalanceSide(
                      label: 'Depois',
                      balance: preview.after,
                      amountStyle: OweMeTextStyles.valorLinha.copyWith(
                        fontSize: 20,
                        height: 26 / 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (note case final note?) ...[
                const SizedBox(height: OweMeSpacing.s8),
                _Note(note),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// ↻ and the note of a repeating record, under a line.
class _Note extends StatelessWidget {
  final String text;

  const _Note(this.text);

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: neutral.fio)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: OweMeSpacing.s8,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                Icons.repeat,
                size: 16,
                color: context.accentColors.acentoTexto,
              ),
            ),
            Expanded(
              child: Text(
                text,
                style: OweMeTextStyles.secundario.copyWith(
                  color: neutral.tinta2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Agora" or "Depois", the balance, and where it stands. Screen readers
/// hear it as one line: "Depois, R$ 127,00, te deve".
class _BalanceSide extends StatelessWidget {
  final String label;
  final Money balance;
  final TextStyle amountStyle;

  const _BalanceSide({
    required this.label,
    required this.balance,
    required this.amountStyle,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final standing = BalanceStanding.of(balance);
    final isSettled = standing == BalanceStanding.settled;
    final captionStyle = OweMeTextStyles.legenda.copyWith(
      color: neutral.tinta2,
    );

    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: captionStyle),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: isSettled
                ? Text(
                    'Quites',
                    maxLines: 1,
                    style: amountStyle.copyWith(color: neutral.tinta),
                  )
                : MoneyText(
                    balance,
                    variant: MoneyTextVariant.row,
                    style: amountStyle,
                    color: standing.moneyColor(context),
                  ),
          ),
          Text(
            isSettled ? 'ninguém deve nada' : standing.phrase,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: captionStyle,
          ),
        ],
      ),
    );
  }
}
