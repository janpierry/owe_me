import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';

/// The favorite descriptions of the record flow's second step, as chips that
/// wrap onto as many lines as they need (`AnotarDescricao`,
/// `AnotarDescricaoMuitas`, `AnotarDescricaoEditar`).
///
/// - A chip is a small star and the text; tapping it picks that description.
/// - The chip whose text is already typed shows a blue ✓ instead
///   (`AnotarDescricaoEstrela`).
/// - With [onRemoved], the chips are being edited: no star, and a red ✕ at
///   the end that takes the favorite out. Tapping the chip itself does
///   nothing then.
///
/// A long description ends in "…" at the width of the screen.
class RecordFavoriteChips extends StatelessWidget {
  final List<FavoriteDescription> favorites;
  final bool Function(FavoriteDescription favorite) isSelected;
  final ValueChanged<FavoriteDescription> onSelected;

  /// Set while editing the favorites.
  final ValueChanged<FavoriteDescription>? onRemoved;

  const RecordFavoriteChips({
    super.key,
    required this.favorites,
    required this.isSelected,
    required this.onSelected,
    this.onRemoved,
  });

  @override
  Widget build(BuildContext context) {
    final onRemoved = this.onRemoved;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final favorite in favorites)
          onRemoved == null
              ? _FavoriteChip(
                  label: favorite.description,
                  isSelected: isSelected(favorite),
                  onTap: () => onSelected(favorite),
                )
              : _RemovableFavoriteChip(
                  label: favorite.description,
                  onRemoved: () => onRemoved(favorite),
                ),
      ],
    );
  }
}

class _FavoriteChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FavoriteChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final accent = context.accentColors;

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
                // The star sits 4 px further in than the ✓.
                padding: EdgeInsetsDirectional.fromSTEB(
                  isSelected ? 8 : 12,
                  0,
                  14,
                  0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSelected)
                      Icon(Icons.check, size: 18, color: accent.acentoTexto)
                    else
                      Icon(Icons.star, size: 16, color: neutral.tinta2),
                    const SizedBox(width: 6),
                    Flexible(child: _ChipLabel(label)),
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

class _RemovableFavoriteChip extends StatelessWidget {
  static const double _removeButtonSize = 44;

  final String label;
  final VoidCallback onRemoved;

  const _RemovableFavoriteChip({required this.label, required this.onRemoved});

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    return Container(
      height: OweMeSizes.chip,
      padding: const EdgeInsetsDirectional.only(start: 14),
      decoration: ShapeDecoration(
        color: neutral.superficie,
        shape: StadiumBorder(side: BorderSide(color: neutral.contornoSuave)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: _ChipLabel(label)),
          const SizedBox(width: 2),
          IconButton(
            onPressed: onRemoved,
            tooltip: 'Tirar $label das favoritas',
            icon: const Icon(Icons.close, size: 18),
            color: Theme.of(context).colorScheme.error,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(
              width: _removeButtonSize,
              height: _removeButtonSize,
            ),
            style: const ButtonStyle(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipLabel extends StatelessWidget {
  final String text;

  const _ChipLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: OweMeTextStyles.rotulo.copyWith(
        color: context.neutralColors.tinta,
      ),
    );
  }
}
