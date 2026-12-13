import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_radii.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';

/// The card of the record flow's review: its [sections] one under the other,
/// split by a line that starts at the text's margin (`AnotarResumo`).
///
/// The review puts the person, type and amount first, then the description,
/// then "Quando". The "Repetir" row (#68) goes last, as one more section.
class RecordSummaryCard extends StatelessWidget {
  final List<Widget> sections;

  const RecordSummaryCard({super.key, required this.sections});

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    return Semantics(
      container: true,
      label: 'Resumo da anotação',
      explicitChildNodes: true,
      child: Material(
        color: neutral.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: OweMeRadii.cardBorder,
          side: BorderSide(color: neutral.fio),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, section) in sections.indexed) ...[
              if (index > 0)
                const Divider(indent: OweMeSpacing.screenMargin, height: 1),
              section,
            ],
          ],
        ),
      ),
    );
  }
}
