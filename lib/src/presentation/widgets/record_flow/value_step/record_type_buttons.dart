import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';

/// The type buttons of the record flow's first step, side by side in the
/// order Me deve · Eu devo · Me pagou (`docs/design/proposta.md` §3.3 and
/// §4.4).
///
/// One tap switches the type. The selected button has a 2 px blue border, a
/// light blue background, a bold label and a ✓ in its corner, so the choice
/// doesn't rest on color alone. Screen readers hear them as radio buttons.
class RecordTypeButtons extends StatelessWidget {
  final RecordKind selected;
  final ValueChanged<RecordKind> onChanged;

  /// The kinds that can be chosen; the others are dimmed. All by default.
  final Set<RecordKind> enabled;

  const RecordTypeButtons({
    super.key,
    required this.selected,
    required this.onChanged,
    this.enabled = const {...RecordKind.values},
  });

  @override
  Widget build(BuildContext context) {
    // IntrinsicHeight + stretch: when a label wraps at a large text scale,
    // every button grows to the tallest one.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, kind) in RecordKind.values.indexed) ...[
            if (index > 0) const SizedBox(width: 8),
            Expanded(
              child: _TypeButton(
                kind: kind,
                isSelected: kind == selected,
                onPressed: enabled.contains(kind)
                    ? () => onChanged(kind)
                    : null,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TypeButton extends StatelessWidget {
  static const double _minHeight = 76;

  final RecordKind kind;
  final bool isSelected;

  /// Null when the kind can't be chosen.
  final VoidCallback? onPressed;

  const _TypeButton({
    required this.kind,
    required this.isSelected,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final accent = context.accentColors;
    final isEnabled = onPressed != null;

    return MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: isSelected,
        enabled: isEnabled,
        child: Opacity(
          opacity: isEnabled ? 1 : 0.38,
          child: Material(
            color: isSelected ? accent.acentoFundo : neutral.superficie,
            shape: RoundedRectangleBorder(
              borderRadius: OweMeRadii.listBorder,
              side: isSelected
                  ? BorderSide(color: accent.acentoTexto, width: 2)
                  : BorderSide(color: neutral.contornoSuave),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _minHeight),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 4,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            kind.icon,
                            size: 24,
                            color: kind.iconColor(context),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            kind.label,
                            textAlign: TextAlign.center,
                            style: OweMeTextStyles.rotulo.copyWith(
                              height: 18 / 14,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: neutral.tinta,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      PositionedDirectional(
                        top: 6,
                        end: 6,
                        child: ExcludeSemantics(
                          child: Container(
                            width: 18,
                            height: 18,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: accent.acentoTexto,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.check,
                              size: 12,
                              color: neutral.papel,
                            ),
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
