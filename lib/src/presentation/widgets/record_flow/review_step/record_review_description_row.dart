import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';

/// The review's description row: "Descrição" over the text, or "Sem
/// descrição", and the favorite star beside it (`AnotarResumo`).
///
/// Tapping the row goes back to the description step. The star works as the
/// one in that step: blue and filled when the text is a favorite, gray and
/// hollow when it isn't yet.
class RecordReviewDescriptionRow extends StatelessWidget {
  final String? description;
  final VoidCallback onTap;

  /// Whether [description] is a favorite: the star is filled.
  final bool isFavorite;

  /// Null hides the star: there is no description, or the favorites aren't
  /// known.
  final VoidCallback? onStarPressed;

  const RecordReviewDescriptionRow({
    super.key,
    required this.description,
    required this.onTap,
    required this.isFavorite,
    required this.onStarPressed,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final accent = context.accentColors;
    final description = this.description;
    final onStarPressed = this.onStarPressed;
    final hasStar = onStarPressed != null;

    final row = MergeSemantics(
      child: Semantics(
        button: true,
        hint: 'Alterar descrição',
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              OweMeSpacing.screenMargin,
              OweMeSpacing.s12,
              hasStar ? OweMeSpacing.s4 : OweMeSpacing.s16,
              OweMeSpacing.s12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Descrição',
                        style: OweMeTextStyles.secundario.copyWith(
                          color: neutral.tinta2,
                        ),
                      ),
                      Text(
                        description ?? 'Sem descrição',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OweMeTextStyles.corpo.copyWith(
                          fontWeight: FontWeight.w400,
                          color: description == null
                              ? neutral.tinta2
                              : neutral.tinta,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: OweMeSpacing.s8),
                Icon(Icons.chevron_right, size: 20, color: neutral.tinta2),
              ],
            ),
          ),
        ),
      ),
    );

    if (!hasStar) return row;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: OweMeSpacing.s8),
      child: Row(
        children: [
          Expanded(child: row),
          IconButton(
            isSelected: isFavorite,
            onPressed: onStarPressed,
            tooltip: isFavorite
                ? 'Tirar das favoritas'
                : 'Salvar como favorita',
            icon: const Icon(Icons.star_border, size: 22),
            selectedIcon: const Icon(Icons.star, size: 22),
            style: ButtonStyle(
              minimumSize: const WidgetStatePropertyAll(
                Size.square(OweMeSizes.minTouchTarget),
              ),
              foregroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? accent.acentoTexto
                    : neutral.tinta2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
