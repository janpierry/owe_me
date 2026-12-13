import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/money_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/core/presentation/platform/system_clipboard_preview.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/enums/balance_standing.dart';
import 'package:owe_me/src/presentation/widgets/shared/money_text.dart';

/// The person page's balance card: the balance as a sentence ("Ana Paula te
/// deve") over the amount, on a background tinted by who owes whom
/// (`docs/design/proposta.md` §3.6 and §4.4).
///
/// Right after the amount, an icon copies it ("R$ 95,00") to send by
/// message; a long press on the amount does the same (§3.7 A). When the two
/// are quits there is no amount, so nothing to copy.
///
/// It has a fixed [height], ready to become one page of a `PageView`.
class PersonBalanceCard extends StatefulWidget {
  final Debtor person;

  /// The card's height in the design, kept whatever the content.
  static const double height = 116;

  /// How long the copy icon stays a ✓, and the "Valor copiado" snackbar
  /// stays up.
  static const Duration copiedFeedbackDuration = Duration(seconds: 2);

  const PersonBalanceCard({super.key, required this.person});

  /// The text copied for [balance]: the amount as shown, without a sign
  /// ("R$ 95,00"). `intl` puts a no-break space (U+00A0) after "R$", which
  /// some apps paste oddly, so it becomes a normal space.
  static String copiedText(Money balance) =>
      MoneyFormatter.toStringCurrency(Money(cents: balance.cents.abs()))
          .replaceAll(' ', ' ');

  @override
  State<PersonBalanceCard> createState() => _PersonBalanceCardState();
}

class _PersonBalanceCardState extends State<PersonBalanceCard> {
  /// Running while the copy icon shows ✓.
  Timer? _copiedTimer;

  /// The phrase above the amount: 15 / 20, weight 600. Not in the proposal's
  /// token table; the artboards draw it this way.
  static final TextStyle _phraseStyle = OweMeTextStyles.rotulo.copyWith(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
  );

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    final text = PersonBalanceCard.copiedText(widget.person.totalDebt);
    final messenger = ScaffoldMessenger.of(context);
    final view = View.of(context);
    final textDirection = Directionality.of(context);

    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;

    _copiedTimer?.cancel();
    setState(() {
      _copiedTimer = Timer(PersonBalanceCard.copiedFeedbackDuration, () {
        if (mounted) setState(() => _copiedTimer = null);
      });
    });
    unawaited(
      SemanticsService.sendAnnouncement(
        view,
        'Valor copiado: $text',
        textDirection,
      ),
    );

    // Android 13+ previews the copied text itself; elsewhere, say so here.
    if (await SystemClipboardPreview.isShown()) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Valor copiado'),
          duration: PersonBalanceCard.copiedFeedbackDuration,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final money = context.moneyColors;
    final person = widget.person;
    final standing = BalanceStanding.of(person.totalDebt);

    final (background, phrase) = switch (standing) {
      BalanceStanding.owesMe => (
        money.aFavorFundo,
        '${person.nickname} te deve',
      ),
      BalanceStanding.iOwe => (
        money.contraFundo,
        'Você deve para ${person.nickname}',
      ),
      BalanceStanding.settled => (
        neutral.superficie2,
        'Você e ${person.nickname} estão',
      ),
    };

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          // The copy icon's touch target reaches into the card's right
          // padding, which the phrase keeps.
          padding: const EdgeInsetsDirectional.only(end: OweMeSpacing.s12),
          child: Text(
            phrase,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _phraseStyle.copyWith(color: neutral.tinta),
          ),
        ),
        const SizedBox(height: 2),
        if (standing == BalanceStanding.settled)
          Text(
            'Quites',
            style: OweMeTextStyles.numeroTotal.copyWith(color: neutral.tinta),
          )
        else
          _amountRow(standing.moneyColor(context)),
      ],
    );

    return Container(
      height: PersonBalanceCard.height,
      // 8 px on the right instead of 20: the copy icon's 48 px target
      // reaches 12 px into the padding, so it doesn't push the amount.
      padding: const EdgeInsetsDirectional.fromSTEB(
        OweMeSpacing.s20,
        OweMeSpacing.s16,
        OweMeSpacing.s8,
        OweMeSpacing.s16,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: OweMeRadii.cardBorder,
      ),
      // The height is fixed, so with a large system font the content shrinks
      // as a whole to fit, instead of overflowing.
      child: LayoutBuilder(
        builder: (context, constraints) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: SizedBox(width: constraints.maxWidth, child: content),
        ),
      ),
    );
  }

  Widget _amountRow(Color color) {
    final copied = _copiedTimer != null;
    final neutral = context.neutralColors;

    return Row(
      children: [
        Flexible(
          child: GestureDetector(
            onLongPress: _copy,
            // A large amount shrinks; the icon keeps its size.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: MoneyText(
                widget.person.totalDebt,
                variant: MoneyTextVariant.display,
                color: color,
              ),
            ),
          ),
        ),
        const SizedBox(width: OweMeSpacing.s4),
        IconButton(
          onPressed: _copy,
          tooltip: 'Copiar valor',
          iconSize: 20,
          color: copied ? context.accentColors.acentoTexto : neutral.tinta2,
          icon: Icon(copied ? Icons.check : Icons.content_copy),
        ),
      ],
    );
  }
}
