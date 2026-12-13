import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/widgets/shared/person_avatar.dart';

/// The people of the record flow's first step: a chip per person (avatar and
/// nickname) in a horizontal list, then a "Nova pessoa" chip (`AnotarValor`).
///
/// The selected chip trades its avatar for a blue ✓. The list runs to the
/// screen's edges and scrolls sideways; [padding] lines its ends up with the
/// rest of the page.
class RecordPersonChips extends StatelessWidget {
  final List<Debtor> debtors;
  final bool Function(Debtor debtor) isSelected;

  /// Null when the person is fixed: the chips don't respond.
  final ValueChanged<Debtor>? onSelected;

  /// Opens "Nova pessoa"; no such chip when null.
  final VoidCallback? onAddPressed;

  final EdgeInsetsGeometry padding;

  const RecordPersonChips({
    super.key,
    required this.debtors,
    required this.isSelected,
    required this.onSelected,
    required this.onAddPressed,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final onSelected = this.onSelected;
    final onAddPressed = this.onAddPressed;
    final accent = context.accentColors;

    final chips = [
      for (final debtor in debtors)
        _PersonChip(
          label: debtor.nickname,
          isSelected: isSelected(debtor),
          leading: isSelected(debtor)
              ? Icon(Icons.check, size: 18, color: accent.acentoTexto)
              : PersonAvatar(
                  nickname: debtor.nickname,
                  size: PersonAvatarSize.small,
                ),
          onTap: onSelected == null ? null : () => onSelected(debtor),
        ),
      if (onAddPressed != null)
        _PersonChip(
          label: 'Nova pessoa',
          isDashed: true,
          leading: Padding(
            padding: const EdgeInsetsDirectional.only(start: 4),
            child: Icon(Icons.add, size: 18, color: accent.acentoTexto),
          ),
          onTap: onAddPressed,
        ),
    ];

    return SizedBox(
      height: OweMeSizes.minTouchTarget,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: chips.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) => Center(child: chips[index]),
      ),
    );
  }
}

class _PersonChip extends StatelessWidget {
  /// Long nicknames end in "…" past this width (`docs/design/proposta.md` §5,
  /// "Detalhes gerais").
  static const double _maxLabelWidth = 200;

  final String label;
  final Widget leading;
  final bool isSelected;
  final bool isDashed;
  final VoidCallback? onTap;

  const _PersonChip({
    required this.label,
    required this.leading,
    required this.onTap,
    this.isSelected = false,
    this.isDashed = false,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final accent = context.accentColors;

    final BorderSide side;
    if (isDashed) {
      side = BorderSide.none;
    } else if (isSelected) {
      side = BorderSide(color: accent.acentoTexto, width: 1.5);
    } else {
      side = BorderSide(color: neutral.contornoSuave);
    }

    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isDashed ? null : isSelected,
        child: Material(
          color: isSelected ? accent.acentoFundo : neutral.superficie,
          shape: StadiumBorder(side: side),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: CustomPaint(
              foregroundPainter: isDashed
                  ? _DashedStadiumPainter(color: neutral.contornoSuave)
                  : null,
              child: SizedBox(
                height: OweMeSizes.chip,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 14, 0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      leading,
                      const SizedBox(width: 6),
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: _maxLabelWidth,
                        ),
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
      ),
    );
  }
}

/// A 1 px dashed outline around a stadium, for the "Nova pessoa" chip.
/// Flutter's borders are solid only.
class _DashedStadiumPainter extends CustomPainter {
  static const double _dash = 4;
  static const double _gap = 3;

  final Color color;

  const _DashedStadiumPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(0.5);
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in outline.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += _dash + _gap) {
        canvas.drawPath(metric.extractPath(start, start + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedStadiumPainter oldDelegate) =>
      oldDelegate.color != color;
}
