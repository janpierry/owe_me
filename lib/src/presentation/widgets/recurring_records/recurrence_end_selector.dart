import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';

/// "Até quando" on "Editar repetição": "Sem fim" | "Por meses" in one pill
/// (`EditarRepeticao`). The one that is on has a light blue background and a
/// ✓ before its label.
///
/// Each label stays on one line. [minWidth] says how wide the pill must be
/// for that at the current text size; the page puts it under "Dia do mês"
/// when it can't have that much beside it.
class RecurrenceEndSelector extends StatelessWidget {
  static const _labels = {false: 'Sem fim', true: 'Por meses'};
  static const double _iconSize = 18;
  static const double _gap = 6;
  static const double _padding = OweMeSpacing.s4;
  static const double _border = 1;

  static final TextStyle _labelStyle = OweMeTextStyles.rotulo.copyWith(
    fontWeight: FontWeight.w600,
  );

  /// Whether "Por meses" is on.
  final bool hasEnd;
  final ValueChanged<bool> onChanged;

  const RecurrenceEndSelector({
    super.key,
    required this.hasEnd,
    required this.onChanged,
  });

  /// The narrowest the pill can be with both labels on one line at the text
  /// size of [context]: two equal segments, each fitting the longer label
  /// with the ✓, plus the borders.
  static double minWidth(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    var longest = 0.0;
    for (final label in _labels.values) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: _labelStyle),
        textScaler: textScaler,
        textDirection: textDirection,
        maxLines: 1,
      )..layout();
      if (painter.width > longest) longest = painter.width;
      painter.dispose();
    }
    final segment = _padding * 2 + _iconSize + _gap + longest;
    return segment * 2 + _border * 3;
  }

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final side = BorderSide(color: neutral.contorno, width: _border);
    return Semantics(
      label: 'Até quando',
      container: true,
      explicitChildNodes: true,
      // The outline is drawn over the segments, which the pill clips.
      child: Material(
        color: neutral.superficie,
        shape: StadiumBorder(side: side),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: OweMeSizes.chip,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _segment(context, value: false)),
              VerticalDivider(
                width: _border,
                thickness: _border,
                color: side.color,
              ),
              Expanded(child: _segment(context, value: true)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _segment(BuildContext context, {required bool value}) {
    final neutral = context.neutralColors;
    final accent = context.accentColors;
    final isSelected = value == hasEnd;
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: isSelected ? accent.acentoFundo : neutral.superficie,
        child: InkWell(
          onTap: () {
            if (!isSelected) onChanged(value);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _padding),
            child: Center(
              // A guard for the narrowest screens at the largest text: the
              // label shrinks rather than wraps.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: _gap,
                  children: [
                    if (isSelected)
                      Icon(
                        Icons.check,
                        size: _iconSize,
                        color: accent.acentoTexto,
                      ),
                    Text(
                      _labels[value]!,
                      maxLines: 1,
                      style: _labelStyle.copyWith(color: neutral.tinta),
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
