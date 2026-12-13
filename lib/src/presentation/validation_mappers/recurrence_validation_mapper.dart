import 'package:owe_me/src/domain/validation/failures/recurrence_validation_failures.dart';
import 'package:owe_me/src/domain/validation/rules/recurrence_rules.dart';

extension RecurrenceFailureDisplay on RecurrenceValidationFailure {
  String get uiMessage => switch (this) {
    RecurrenceDayOfMonthOutOfRangeFailure() =>
      'Escolha um dia entre ${RecurrenceRules.minDayOfMonth} e '
          '${RecurrenceRules.maxDayOfMonth}.',
    RecurrenceOccurrencesBelowMinimumFailure() =>
      'Escolha pelo menos ${RecurrenceRules.minOccurrences} meses.',
    RecurrenceStartDateInFutureFailure() =>
      'A primeira anotação não pode ser no futuro.',
  };
}
