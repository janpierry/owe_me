import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/core/presentation/text_input_formatters/currency_input_formatter.dart';
import 'package:owe_me/src/core/presentation/utils/money_utils.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';

/// The amount being typed in the record flow's first step: a small "R$" and
/// the number in `numeroTotal`, over an underline that is blue while typing
/// and red on an error (`docs/design/proposta.md` §4.4, "Campo de valor").
///
/// It types like the app's other amount fields: digits fill from the cents
/// ("3200" → "32,00"). It shows [amount] and reports each edit through
/// [onChanged]; when [amount] changes from elsewhere, the text follows it.
class RecordAmountField extends StatefulWidget {
  final Money amount;
  final ValueChanged<Money> onChanged;

  /// The keyboard's action key. The field keeps the focus: the step decides
  /// what happens next.
  final VoidCallback onSubmitted;

  /// What the action key reads: done (✓) when it submits, next (→) when
  /// another field comes after (#43).
  final TextInputAction textInputAction;

  final bool hasError;
  final FocusNode focusNode;
  final bool autofocus;

  const RecordAmountField({
    super.key,
    required this.amount,
    required this.onChanged,
    required this.onSubmitted,
    required this.focusNode,
    this.textInputAction = TextInputAction.done,
    this.hasError = false,
    this.autofocus = false,
  });

  @override
  State<RecordAmountField> createState() => _RecordAmountFieldState();
}

class _RecordAmountFieldState extends State<RecordAmountField> {
  final _formatter = CurrencyInputFormatter(withSymbol: false);
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _format(widget.amount));
    widget.focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(RecordAmountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_onFocusChanged);
      widget.focusNode.addListener(_onFocusChanged);
    }
    if (MoneyUtils.fromStringCurrency(_controller.text) != widget.amount) {
      final text = _format(widget.amount);
      _controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChanged);
    _controller.dispose();
    super.dispose();
  }

  // The underline's color follows the focus.
  void _onFocusChanged() => setState(() {});

  String _format(Money amount) => _formatter.formatNumber(amount.cents);

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final underline = widget.hasError
        ? Theme.of(context).colorScheme.error
        : widget.focusNode.hasFocus
        ? context.accentColors.acentoTexto
        : neutral.contorno;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: underline, width: 2)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              'R\$',
              style: OweMeTextStyles.numeroTotalMoeda.copyWith(
                color: neutral.tinta2,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: widget.focusNode,
                autofocus: widget.autofocus,
                keyboardType: TextInputType.number,
                textInputAction: widget.textInputAction,
                inputFormatters: [_formatter],
                onChanged: (text) =>
                    widget.onChanged(MoneyUtils.fromStringCurrency(text)),
                // Replaces the default, which would close the keyboard.
                onEditingComplete: widget.onSubmitted,
                // Zero reads as a placeholder, as in `AnotarErro`.
                style: OweMeTextStyles.numeroTotal.copyWith(
                  color: widget.amount == Money.zero
                      ? neutral.tinta2
                      : neutral.tinta,
                ),
                // The underline above stands for the field's border: none of
                // the theme's outlined borders here.
                decoration: const InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
