import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';

/// How "Editar repetição" closed, when it changed something. The page closes
/// with null when the user goes back without saving.
sealed class RecurrenceEditResult {
  /// The recurrence as it is now saved.
  final RecurringOweRecord recurrence;

  const RecurrenceEditResult(this.recurrence);
}

/// "Salvar": the new terms apply from the next record.
final class RecurrenceSaved extends RecurrenceEditResult {
  const RecurrenceSaved(super.recurrence);
}

/// "Encerrar": no more records.
final class RecurrenceEnded extends RecurrenceEditResult {
  const RecurrenceEnded(super.recurrence);
}

extension RecurrenceEditResultDisplay on RecurrenceEditResult {
  /// The snackbar once "Editar repetição" closed.
  String get message => switch (this) {
    RecurrenceSaved() => 'Repetição salva',
    RecurrenceEnded() => 'Repetição encerrada',
  };
}
