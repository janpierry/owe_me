import 'package:owe_me/src/domain/validation/failures/recurrence_validation_failures.dart';

class RecurrenceRules {
  const RecurrenceRules._();

  static const minDayOfMonth = 1;
  static const maxDayOfMonth = 31;

  /// One occurrence is a plain record, so a recurrence with an end repeats at
  /// least twice.
  static const minOccurrences = 2;

  /// [occurrences] is `null` for a recurrence with no end.
  static RecurrenceValidationFailure? validate({
    required int dayOfMonth,
    required int? occurrences,
  }) {
    if (dayOfMonth < minDayOfMonth || dayOfMonth > maxDayOfMonth) {
      return const RecurrenceDayOfMonthOutOfRangeFailure();
    }

    if (occurrences != null && occurrences < minOccurrences) {
      return const RecurrenceOccurrencesBelowMinimumFailure();
    }

    return null;
  }

  /// Checked when a recurrence is added, not when a rule is built: a stored
  /// recurrence must stay loadable even if the device clock moves back.
  static RecurrenceValidationFailure? validateStartDate({
    required DateTime startDate,
    required DateTime today,
  }) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final todayDate = DateTime(today.year, today.month, today.day);
    if (start.isAfter(todayDate)) {
      return const RecurrenceStartDateInFutureFailure();
    }

    return null;
  }
}
