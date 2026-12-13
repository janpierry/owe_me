import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/presentation/models/enums/record_step.dart';

/// The record flow's step indicator: the steps by name, joined by short
/// dashes, under the title "Nova anotação" (option A of `PassosComparacao`,
/// `docs/design/proposta.md` §3.3).
///
/// - The [current] step is a filled blue circle with its number, and its name
///   is bold.
/// - The steps before it are done: a ✓ on light blue.
/// - The steps after it are outlined, with the number in gray.
/// - The dashes are blue up to the current step.
///
/// Screen readers hear "Passo 1 de 3", then each name, the current one as
/// selected. With a large text scale the row shrinks to fit the header.
class RecordStepper extends StatelessWidget {
  /// The steps of this record, in order: see [RecordStep.stepsFor].
  final List<RecordStep> steps;

  /// One of [steps].
  final RecordStep current;

  const RecordStepper({super.key, required this.steps, required this.current});

  @override
  Widget build(BuildContext context) {
    final currentIndex = steps.indexOf(current);
    return Semantics(
      container: true,
      label: 'Passo ${currentIndex + 1} de ${steps.length}',
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, step) in steps.indexed)
              _StepItem(
                number: index + 1,
                label: step.label,
                progress: index < currentIndex
                    ? _StepProgress.done
                    : index == currentIndex
                    ? _StepProgress.current
                    : _StepProgress.upcoming,
                isFirst: index == 0,
              ),
          ],
        ),
      ),
    );
  }
}

enum _StepProgress { done, current, upcoming }

class _StepItem extends StatelessWidget {
  static const double _circleSize = 20;
  static const double _dashWidth = 16;

  final int number;
  final String label;
  final _StepProgress progress;
  final bool isFirst;

  const _StepItem({
    required this.number,
    required this.label,
    required this.progress,
    required this.isFirst,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final accent = context.accentColors;
    final isCurrent = progress == _StepProgress.current;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!isFirst) ...[
          const SizedBox(width: 8),
          // The dash leads into this step: blue once the flow has reached it.
          Container(
            width: _dashWidth,
            height: 2,
            decoration: BoxDecoration(
              color: progress == _StepProgress.upcoming
                  ? neutral.contornoSuave
                  : accent.acentoTexto,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
          const SizedBox(width: 6),
        ],
        ExcludeSemantics(child: _circle(neutral, accent)),
        const SizedBox(width: 6),
        Semantics(
          container: true,
          selected: isCurrent,
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: OweMeTextStyles.secundario.copyWith(
              fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w500,
              color: isCurrent ? neutral.tinta : neutral.tinta2,
            ),
          ),
        ),
      ],
    );
  }

  Widget _circle(NeutralColors neutral, AccentColors accent) {
    final numberStyle = OweMeTextStyles.legenda.copyWith(
      fontSize: 11,
      height: 1,
      fontWeight: FontWeight.w700,
    );
    return switch (progress) {
      _StepProgress.current => Container(
        width: _circleSize,
        height: _circleSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: accent.acento, shape: BoxShape.circle),
        child: Text(
          '$number',
          style: numberStyle.copyWith(color: accent.noAcento),
        ),
      ),
      _StepProgress.done => Container(
        width: _circleSize,
        height: _circleSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: accent.acentoFundo,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.check, size: 12, color: accent.acentoTexto),
      ),
      _StepProgress.upcoming => Container(
        width: _circleSize,
        height: _circleSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: neutral.contorno, width: 1.5),
        ),
        child: Text(
          '$number',
          style: numberStyle.copyWith(color: neutral.tinta2),
        ),
      ),
    };
  }
}
