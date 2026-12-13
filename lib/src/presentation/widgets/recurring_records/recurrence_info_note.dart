import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';

/// A light blue note with ↻, about a recurrence (`EditarRepeticao`,
/// `EditarOcorrencia`): what an edit changes, or where a record came from.
/// It may end with a text button ([actionLabel]), as "Editar a repetição".
class RecurrenceInfoNote extends StatelessWidget {
  /// The text; a span may be bold, as the recurrence's name.
  final InlineSpan text;

  final String? actionLabel;
  final VoidCallback? onAction;

  const RecurrenceInfoNote({
    super.key,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final accent = context.accentColors;
    final actionLabel = this.actionLabel;

    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: accent.acentoFundo,
          borderRadius: OweMeRadii.listBorder,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            OweMeSpacing.s16,
            14,
            OweMeSpacing.s16,
            actionLabel == null ? 14 : OweMeSpacing.s8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: OweMeSpacing.s4,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.repeat,
                      size: 20,
                      color: accent.acentoTexto,
                    ),
                  ),
                  Expanded(
                    child: Text.rich(
                      text,
                      style: OweMeTextStyles.rotulo.copyWith(
                        fontWeight: FontWeight.w400,
                        color: neutral.tinta,
                      ),
                    ),
                  ),
                ],
              ),
              if (actionLabel != null)
                Padding(
                  // The button's own 12 px start the text under the note's.
                  padding: const EdgeInsetsDirectional.only(start: 18),
                  child: TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      foregroundColor: accent.acentoTexto,
                      textStyle: OweMeTextStyles.botaoTexto,
                      padding: const EdgeInsets.symmetric(
                        horizontal: OweMeSpacing.s12,
                      ),
                    ),
                    child: Text(actionLabel),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
