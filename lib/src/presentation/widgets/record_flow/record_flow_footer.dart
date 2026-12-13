import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/presentation/widgets/shared/owe_me_bottom_action_area.dart';

/// The footer of the record flow's steps: the main button in an
/// [OweMeBottomActionArea], on `superficie` under a 1 px `fio` line
/// (`docs/design/proposta.md` §3.3, "O rodapé e o teclado").
///
/// The button keeps the area's 16 px sides; the artboards use 20, a gap the
/// proposal accepts. A [leading] action, as "Excluir" when editing
/// (`EditarRegistro`), sits before it, and the main button takes the rest of
/// the width.
class RecordFlowFooter extends StatelessWidget {
  /// Its height above the system's bottom inset: the line, the button and
  /// 16 px above and below it. A snackbar shown with the footer keeps this
  /// much clear, so it doesn't cover the button.
  static const double height = 1 + 16 + OweMeSizes.bottomActionButton + 16;

  final String label;

  /// Shown instead of [label] when [label] doesn't fit on one line, as on a
  /// narrow screen or with large text: "Salvar" for "Salvar alterações".
  final String? shortLabel;

  /// Drawn before [label], as the ✓ of "Anotar" (`AnotarResumo`).
  final IconData? icon;

  /// Null turns the button off, as while saving.
  final VoidCallback? onPressed;

  /// A secondary action before the main button.
  final Widget? leading;

  const RecordFlowFooter({
    super.key,
    required this.label,
    required this.onPressed,
    this.shortLabel,
    this.icon,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final shortLabel = this.shortLabel;
    final Widget text = shortLabel == null
        ? Text(label)
        : _FittingLabel(label: label, shortLabel: shortLabel);
    final Widget button = SizedBox(
      width: double.infinity,
      height: OweMeSizes.bottomActionButton,
      child: icon == null
          ? FilledButton(onPressed: onPressed, child: text)
          : FilledButton.icon(
              onPressed: onPressed,
              icon: Icon(icon, size: 20),
              label: text,
            ),
    );
    final leading = this.leading;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: neutral.superficie,
        border: Border(top: BorderSide(color: neutral.fio)),
      ),
      child: OweMeBottomActionArea(
        child: leading == null
            ? button
            : Row(
                children: [
                  leading,
                  const SizedBox(width: OweMeSpacing.s8),
                  Expanded(child: button),
                ],
              ),
      ),
    );
  }
}

/// [label] on one line when it fits the button, [shortLabel] otherwise. The
/// text is measured in the button's own style and the user's text size.
class _FittingLabel extends StatelessWidget {
  final String label;
  final String shortLabel;

  const _FittingLabel({required this.label, required this.shortLabel});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(
            text: label,
            style: DefaultTextStyle.of(context).style,
          ),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final fits = painter.width <= constraints.maxWidth;
        painter.dispose();
        return Text(fits ? label : shortLabel, maxLines: 1);
      },
    );
  }
}
