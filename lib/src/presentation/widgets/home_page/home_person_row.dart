import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/models/enums/balance_standing.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';
import 'package:owe_me/src/presentation/widgets/shared/person_avatar.dart';

/// A row of the Home's people list: avatar, nickname, "te deve", "você deve"
/// or "quites", and the balance in its money color, without a sign
/// (`docs/design/proposta.md` §4.4, "Linha de pessoa").
///
/// The whole row is one tap target; it has no action buttons of its own
/// (#42).
///
/// A [highlighted] row, the person a record was just saved for, is tinted
/// with `acentoFundo` (`HomeConfirmado`). The tint comes on at once and fades
/// out when [highlighted] turns off; with animations off there is no tint.
class HomePersonRow extends StatelessWidget {
  final Debtor person;
  final VoidCallback onTap;
  final bool highlighted;

  /// Where the divider under a row starts: past the avatar, in line with the
  /// nickname.
  static final double dividerIndent =
      OweMeSpacing.s16 + PersonAvatarSize.regular.diameter + OweMeSpacing.s12;

  /// How long the tint takes to fade out.
  static const Duration highlightFade = Duration(milliseconds: 400);

  const HomePersonRow({
    super.key,
    required this.person,
    required this.onTap,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final standing = BalanceStanding.of(person.totalDebt);
    final tint = context.accentColors.acentoFundo;
    final tinted = highlighted && !MediaQuery.disableAnimationsOf(context);

    // The tint is drawn as ink, on the card's material, so a tap's ripple
    // still shows over it.
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: tinted ? tint : tint.withValues(alpha: 0)),
      duration: tinted ? Duration.zero : highlightFade,
      builder: (context, color, child) => Ink(color: color, child: child),
      child: _content(context, neutral, standing),
    );
  }

  Widget _content(
    BuildContext context,
    NeutralColors neutral,
    BalanceStanding standing,
  ) {
    // One node for screen readers: "Ana Paula, te deve, R$ 95,00".
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 68),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OweMeSpacing.s16,
              vertical: OweMeSpacing.s12,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) => Row(
                children: [
                  PersonAvatar(nickname: person.nickname),
                  const SizedBox(width: OweMeSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          person.nickname,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: OweMeTextStyles.corpo.copyWith(
                            color: neutral.tinta,
                          ),
                        ),
                        Text(
                          standing.phrase,
                          style: OweMeTextStyles.secundario.copyWith(
                            color: neutral.tinta2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: OweMeSpacing.s12),
                  // A huge balance shrinks past half the row instead of
                  // pushing the nickname out (§5, "Detalhes gerais").
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth / 2,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: MoneyText(
                        person.totalDebt,
                        variant: MoneyTextVariant.row,
                        color: standing.moneyColor(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
