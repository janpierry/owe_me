import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';
import 'package:owe_me/src/presentation/widgets/shared/person_avatar.dart';

/// What the first step decided, under the header of the next one: the
/// person's avatar, then "Ana Paula · Me deve · R$ 32,00" (`AnotarDescricao`).
///
/// A long nickname ends in "…"; the type and the amount always show. Screen
/// readers hear it as one line.
class RecordSummaryLine extends StatelessWidget {
  final String nickname;
  final RecordKind kind;
  final Money amount;

  const RecordSummaryLine({
    super.key,
    required this.nickname,
    required this.kind,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final style = OweMeTextStyles.rotulo.copyWith(
      fontWeight: FontWeight.w400,
      color: neutral.tinta2,
    );
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 28),
        child: Row(
          children: [
            PersonAvatar(nickname: nickname, size: PersonAvatarSize.small),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                nickname,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
            Text(' · ${kind.label} · ', maxLines: 1, style: style),
            MoneyText(
              amount,
              variant: MoneyTextVariant.row,
              color: neutral.tinta,
              style: OweMeTextStyles.rotulo.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
