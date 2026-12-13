import 'package:owe_me/src/domain/validation/failures/validation_failure.dart';

sealed class RecurrenceValidationFailure extends ValidationFailure {
  const RecurrenceValidationFailure(super.message);
}

class RecurrenceDayOfMonthOutOfRangeFailure
    extends RecurrenceValidationFailure {
  const RecurrenceDayOfMonthOutOfRangeFailure()
    : super('Day of month must be between 1 and 31.');
}

class RecurrenceOccurrencesBelowMinimumFailure
    extends RecurrenceValidationFailure {
  const RecurrenceOccurrencesBelowMinimumFailure()
    : super('A recurrence with an end must repeat at least twice.');
}

class RecurrenceStartDateInFutureFailure extends RecurrenceValidationFailure {
  const RecurrenceStartDateInFutureFailure()
    : super('A recurrence cannot start in the future.');
}
