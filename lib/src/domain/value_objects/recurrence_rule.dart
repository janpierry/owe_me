import 'dart:math';

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:owe_me/src/domain/validation/failures/recurrence_validation_failures.dart';
import 'package:owe_me/src/domain/validation/rules/recurrence_rules.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

/// When a recurrence creates its records: once a month on [dayOfMonth],
/// starting in the month of [startDate], for [occurrences] months or with no
/// end.
class RecurrenceRule extends Equatable {
  /// The date of the first record, with no time.
  final DateTime startDate;

  /// 1..31, kept as the user chose it. A month shorter than this uses its
  /// last day instead.
  final int dayOfMonth;

  /// How many records the recurrence creates in total; `null` means no end.
  final int? occurrences;

  const RecurrenceRule._({
    required this.startDate,
    required this.dayOfMonth,
    required this.occurrences,
  });

  static Either<RecurrenceValidationFailure, RecurrenceRule> create({
    required DateTime startDate,
    required int dayOfMonth,
    required int? occurrences,
  }) {
    final failure = RecurrenceRules.validate(
      dayOfMonth: dayOfMonth,
      occurrences: occurrences,
    );
    if (failure != null) {
      return Left(failure);
    }
    return Right(
      RecurrenceRule._(
        startDate: DateTime(startDate.year, startDate.month, startDate.day),
        dayOfMonth: dayOfMonth,
        occurrences: occurrences,
      ),
    );
  }

  YearMonth get startPeriod => YearMonth.fromDate(startDate);

  /// The month of the last record, or `null` when the recurrence has no end.
  YearMonth? get lastPeriod {
    final occurrences = this.occurrences;
    if (occurrences == null) {
      return null;
    }
    return startPeriod.plusMonths(occurrences - 1);
  }

  /// Whether [period] is one of the months this rule creates a record for.
  bool covers(YearMonth period) {
    final lastPeriod = this.lastPeriod;
    return period >= startPeriod &&
        (lastPeriod == null || period <= lastPeriod);
  }

  /// The date of the record for [period].
  ///
  /// Day 31 becomes 28 or 29 in February and 30 in April, then 31 again in
  /// May, because the date always comes from [dayOfMonth], never from the
  /// previous month's date.
  DateTime dateFor(YearMonth period) =>
      DateTime(period.year, period.month, min(dayOfMonth, period.daysInMonth));

  // copyWith re-validates through [create] so no change can produce a broken
  // rule. The start date never changes: it anchors the months already created.
  Either<RecurrenceValidationFailure, RecurrenceRule> copyWith({
    int? dayOfMonth,
    int? occurrences,
    bool removeOccurrences = false,
  }) {
    return create(
      startDate: startDate,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      occurrences: removeOccurrences ? null : (occurrences ?? this.occurrences),
    );
  }

  @override
  List<Object?> get props => [startDate, dayOfMonth, occurrences];
}
