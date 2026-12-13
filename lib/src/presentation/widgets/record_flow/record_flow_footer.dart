import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/presentation/widgets/shared/owe_me_bottom_action_area.dart';

/// The footer of the record flow's steps: the main button in an
/// [OweMeBottomActionArea], on `superficie` under a 1 px `fio` line
/// (`docs/design/proposta.md` §3.3, "O rodapé e o teclado").
///
/// The button keeps the area's 16 px sides; the artboards use 20, a gap the
/// proposal accepts.
class RecordFlowFooter extends StatelessWidget {
  /// Its height above the system's bottom inset: the line, the button and
  /// 16 px above and below it. A snackbar shown with the footer keeps this
  /// much clear, so it doesn't cover the button.
  static const double height = 1 + 16 + OweMeSizes.bottomActionButton + 16;

  final String label;

  /// Drawn before [label], as the ✓ of "Anotar" (`AnotarResumo`).
  final IconData? icon;

  /// Null turns the button off, as while saving.
  final VoidCallback? onPressed;

  const RecordFlowFooter({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: neutral.superficie,
        border: Border(top: BorderSide(color: neutral.fio)),
      ),
      child: OweMeBottomActionArea(
        child: SizedBox(
          width: double.infinity,
          height: OweMeSizes.bottomActionButton,
          child: icon == null
              ? FilledButton(onPressed: onPressed, child: Text(label))
              : FilledButton.icon(
                  onPressed: onPressed,
                  icon: Icon(icon, size: 20),
                  label: Text(label),
                ),
        ),
      ),
    );
  }
}
