import 'package:flutter/material.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_sizes.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_spacing.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/recurrence_labels.dart';

/// The confirmation before "Encerrar" a recurrence: it stops creating
/// records, and the ones already created stay. Closes with true when the
/// user taps "Encerrar".
class EndRecurrenceDialog extends StatelessWidget {
  /// How many records the recurrence already created.
  final int recordedCount;

  const EndRecurrenceDialog({super.key, required this.recordedCount});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      insetPadding: const EdgeInsets.all(OweMeSpacing.s24),
      titlePadding: const EdgeInsets.fromLTRB(
        OweMeSpacing.s24,
        OweMeSpacing.s24,
        OweMeSpacing.s24,
        OweMeSpacing.s8,
      ),
      title: Text(
        'Encerrar a repetição?',
        textAlign: TextAlign.center,
        style: OweMeTextStyles.tituloTela.copyWith(
          fontSize: 22,
          height: 28 / 22,
          color: context.neutralColors.tinta,
        ),
      ),
      contentPadding: const EdgeInsets.fromLTRB(
        OweMeSpacing.s24,
        0,
        OweMeSpacing.s24,
        OweMeSpacing.s16,
      ),
      content: Text(
        RecurrenceLabels.endConfirmation(recordedCount),
        textAlign: TextAlign.center,
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(textStyle: OweMeTextStyles.botaoTexto),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colorScheme.error,
            foregroundColor: colorScheme.onError,
            minimumSize: const Size(64, OweMeSizes.bottomActionButton),
            padding: const EdgeInsets.symmetric(horizontal: OweMeSpacing.s24),
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Encerrar'),
        ),
      ],
    );
  }
}
