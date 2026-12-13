import 'package:flutter/material.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/presentation/widgets/recurring_records/recurrence_info_note.dart';

/// On the review of a record a recurrence created (`EditarOcorrencia`):
/// "Esta anotação veio da repetição **Streaming** (todo dia 10). Mudar aqui
/// vale só para ela.", then "Editar a repetição" while it is active.
class SourceRecurrenceNote extends StatelessWidget {
  final RecurringOweRecord recurrence;

  /// "Editar a repetição"; not shown once the recurrence ended.
  final VoidCallback onEditRecurrence;

  const SourceRecurrenceNote({
    super.key,
    required this.recurrence,
    required this.onEditRecurrence,
  });

  @override
  Widget build(BuildContext context) {
    final description = recurrence.description;
    final rule =
        ' (todo dia ${recurrence.rule.dayOfMonth}). Mudar aqui vale '
        'só para ela.';
    return RecurrenceInfoNote(
      text: description == null
          ? TextSpan(text: 'Esta anotação veio de uma repetição$rule')
          : TextSpan(
              children: [
                const TextSpan(text: 'Esta anotação veio da repetição '),
                TextSpan(
                  text: description,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(text: rule),
              ],
            ),
      actionLabel: recurrence.isActive ? 'Editar a repetição' : null,
      onAction: recurrence.isActive ? onEditRecurrence : null,
    );
  }
}
