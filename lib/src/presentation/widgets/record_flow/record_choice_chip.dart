import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';

/// A 44 px pill of the record flow that can be on: the review's "Quando"
/// chips (`AnotarResumo`) and the first step's "Tudo" (`AnotarValorPagou`).
///
/// When on, it has a blue border, a light blue background and a ✓; off, a
/// soft border and [icon], if it has one. A long [label] ends in "…".
class RecordChoiceChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final IconData? icon;
  final VoidCallback onTap;

  const RecordChoiceChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final accent = context.accentColors;
    final icon = this.icon;

    final Widget? leading;
    if (isSelected) {
      leading = Icon(Icons.check, size: 18, color: accent.acentoTexto);
    } else if (icon != null) {
      leading = Padding(
        padding: const EdgeInsetsDirectional.only(start: OweMeSpacing.s4),
        child: Icon(icon, size: 18, color: neutral.tinta2),
      );
    } else {
      leading = null;
    }

    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        child: Material(
          color: isSelected ? accent.acentoFundo : neutral.superficie,
          shape: StadiumBorder(
            side: isSelected
                ? BorderSide(color: accent.acentoTexto, width: 1.5)
                : BorderSide(color: neutral.contornoSuave),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: OweMeSizes.chip,
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: leading == null ? 14 : OweMeSpacing.s8,
                  end: 14,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leading != null) ...[leading, const SizedBox(width: 6)],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OweMeTextStyles.rotulo.copyWith(
                          color: neutral.tinta,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
