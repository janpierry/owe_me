import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/recurrence_labels.dart';

/// How many months a recurrence lasts: − "10 meses" + (`AnotarRepeticao`,
/// `EditarRepeticao`).
///
/// The buttons are 48 px outlined circles; − turns off at [min].
class MonthCountStepper extends StatelessWidget {
  final int count;
  final int min;
  final ValueChanged<int> onChanged;

  const MonthCountStepper({
    super.key,
    required this.count,
    required this.min,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final neutral = context.neutralColors;
    final style = IconButton.styleFrom(
      fixedSize: const Size.square(OweMeSizes.minTouchTarget),
      backgroundColor: neutral.superficie,
      foregroundColor: neutral.tinta,
      side: BorderSide(color: neutral.contorno, width: 1.5),
    );

    return Semantics(
      container: true,
      label: 'Quantos meses',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: OweMeSpacing.s12,
        children: [
          IconButton.outlined(
            tooltip: 'Menos um mês',
            style: style,
            icon: const Icon(Icons.remove, size: 22),
            onPressed: count > min ? () => onChanged(count - 1) : null,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 96),
            child: Semantics(
              liveRegion: true,
              child: Text(
                RecurrenceLabels.months(count),
                textAlign: TextAlign.center,
                style: OweMeTextStyles.valorLinha.copyWith(
                  fontSize: 18,
                  height: 24 / 18,
                  color: neutral.tinta,
                ),
              ),
            ),
          ),
          IconButton.outlined(
            tooltip: 'Mais um mês',
            style: style,
            icon: const Icon(Icons.add, size: 22),
            onPressed: () => onChanged(count + 1),
          ),
        ],
      ),
    );
  }
}
