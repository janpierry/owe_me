import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/failures/owe_record_failures.dart';
import 'package:owe_me/src/domain/failures/recurring_owe_record_failures.dart';
import 'package:owe_me/src/domain/validation/rules/description_rules.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

/// A rule that creates the same debt or credit every month ("Repetir todo
/// mês"). Payments don't repeat, so [oweType] is the whole range.
///
/// The records it creates are ordinary [OweRecord]s, saved when they fall
/// due, so balance, history, editing and deleting work on them unchanged.
class RecurringOweRecord extends Equatable {
  final int? id; // Null ID for new records
  final int debtorId;
  final OweType oweType;
  final RecordAmount amount;
  final String? description;
  final RecurrenceRule rule;

  /// The cursor: the last month a record was created for, `null` before the
  /// first. It only moves forward, so a deleted record never comes back.
  final YearMonth? lastGeneratedPeriod;

  /// When the user ended the recurrence ("Encerrar"), with no time. No record
  /// is created after that; the ones already created stay.
  final DateTime? endedAt;

  const RecurringOweRecord._({
    required this.id,
    required this.debtorId,
    required this.oweType,
    required this.amount,
    required this.description,
    required this.rule,
    required this.lastGeneratedPeriod,
    required this.endedAt,
  });

  static Either<RecurringOweRecordValidationFailure, RecurringOweRecord>
  create({
    required int? id,
    required int debtorId,
    required OweType oweType,
    required RecordAmount amount,
    required String? description,
    required RecurrenceRule rule,
    YearMonth? lastGeneratedPeriod,
    DateTime? endedAt,
  }) {
    if (description != null) {
      final failure = DescriptionRules.validate(description);
      if (failure != null) {
        return Left(RecurringOweRecordValidationFailure(failure));
      }
    }
    return Right(
      RecurringOweRecord._(
        id: id,
        debtorId: debtorId,
        oweType: oweType,
        amount: amount,
        description: description,
        rule: rule,
        lastGeneratedPeriod: lastGeneratedPeriod,
        endedAt: endedAt == null ? null : _dateOnly(endedAt),
      ),
    );
  }

  /// A new recurrence that repeats [firstRecord] every month on its day, for
  /// [occurrences] months or with no end (`null`). [firstRecord] is the 1st
  /// occurrence.
  static Either<RecurringOweRecordValidationFailure, RecurringOweRecord>
  startingWith({
    required OweRecord firstRecord,
    required int debtorId,
    required int? occurrences,
  }) {
    final rule = RecurrenceRule.create(
      startDate: firstRecord.date,
      dayOfMonth: firstRecord.date.day,
      occurrences: occurrences,
    );
    return rule.fold(
      (failure) => Left(RecurringOweRecordValidationFailure(failure)),
      (rule) => create(
        id: null,
        debtorId: debtorId,
        oweType: firstRecord.oweType,
        amount: firstRecord.amount,
        description: firstRecord.description,
        rule: rule,
      ),
    );
  }

  bool get hasEnded => endedAt != null;

  /// Whether every record the rule allows has been created. Editing the limit
  /// below what was already created makes this true right away.
  bool get hasReachedLimit {
    final lastPeriod = rule.lastPeriod;
    final lastGeneratedPeriod = this.lastGeneratedPeriod;
    return lastPeriod != null &&
        lastGeneratedPeriod != null &&
        lastGeneratedPeriod >= lastPeriod;
  }

  /// Still creating records: not ended and below its limit. The rest are the
  /// "Encerradas".
  bool get isActive => !hasEnded && !hasReachedLimit;

  /// The month of the next record, or `null` when no more will be created.
  YearMonth? get nextPeriod {
    if (!isActive) {
      return null;
    }
    return lastGeneratedPeriod?.next ?? rule.startPeriod;
  }

  /// How many months have had a record created, including records deleted
  /// later.
  int get generatedCount {
    final lastGeneratedPeriod = this.lastGeneratedPeriod;
    if (lastGeneratedPeriod == null) {
      return 0;
    }
    return lastGeneratedPeriod.monthsSince(rule.startPeriod) + 1;
  }

  /// The months due by [today] that have no record yet, oldest first: from
  /// [nextPeriod] up to today's month, while the rule covers the month and its
  /// date isn't after [today]. Several months when the app wasn't opened for
  /// a while.
  List<YearMonth> duePeriods(DateTime today) {
    final todayDate = _dateOnly(today);
    final todayPeriod = YearMonth.fromDate(todayDate);
    final due = <YearMonth>[];
    var period = nextPeriod;
    while (period != null &&
        period <= todayPeriod &&
        rule.covers(period) &&
        !rule.dateFor(period).isAfter(todayDate)) {
      due.add(period);
      period = period.next;
    }
    return due;
  }

  /// The record this recurrence creates for [period], linked back to it.
  Either<OweRecordValidationFailure, OweRecord> recordFor(YearMonth period) {
    return OweRecord.create(
      id: null,
      amount: amount,
      date: rule.dateFor(period),
      description: description,
      oweType: oweType,
      recurrenceId: id,
      recurrencePeriod: period,
    );
  }

  /// The records due by [today], and this recurrence with its cursor moved
  /// past them. With nothing due, no records and the recurrence unchanged.
  Either<Failure, RecurrenceGeneration> generateDue(DateTime today) {
    final periods = duePeriods(today);
    if (periods.isEmpty) {
      return Right(RecurrenceGeneration(recurrence: this, records: const []));
    }

    final records = <OweRecord>[];
    for (final period in periods) {
      switch (recordFor(period)) {
        case Left(:final value):
          return Left(value);
        case Right(:final value):
          records.add(value);
      }
    }

    return copyWith(lastGeneratedPeriod: periods.last).map(
      (advanced) =>
          RecurrenceGeneration(recurrence: advanced, records: records),
    );
  }

  /// This recurrence with new terms for the months not created yet. The start
  /// date, the cursor and the records already created stay as they are.
  Either<Failure, RecurringOweRecord> edit({
    required RecordAmount amount,
    required String? description,
    required int dayOfMonth,
    required int? occurrences,
  }) {
    if (hasEnded) {
      return const Left(RecurringOweRecordAlreadyEndedFailure());
    }
    final newRule = rule.copyWith(
      dayOfMonth: dayOfMonth,
      occurrences: occurrences,
      removeOccurrences: occurrences == null,
    );
    return newRule.fold(
      (failure) => Left(RecurringOweRecordValidationFailure(failure)),
      (newRule) => copyWith(
        amount: amount,
        description: description,
        removeDescription: description == null,
        rule: newRule,
      ),
    );
  }

  /// This recurrence ended on [today]: it stops creating records.
  Either<Failure, RecurringOweRecord> end(DateTime today) {
    if (hasEnded) {
      return const Left(RecurringOweRecordAlreadyEndedFailure());
    }
    return copyWith(endedAt: today);
  }

  // copyWith re-validates through [create] so no mutation can produce a broken
  // entity (the always-valid invariant). Returns Either accordingly.
  Either<RecurringOweRecordValidationFailure, RecurringOweRecord> copyWith({
    int? id,
    RecordAmount? amount,
    String? description,
    bool removeDescription = false,
    RecurrenceRule? rule,
    YearMonth? lastGeneratedPeriod,
    DateTime? endedAt,
  }) {
    return create(
      id: id ?? this.id,
      debtorId: debtorId,
      oweType: oweType,
      amount: amount ?? this.amount,
      description: removeDescription ? null : (description ?? this.description),
      rule: rule ?? this.rule,
      lastGeneratedPeriod: lastGeneratedPeriod ?? this.lastGeneratedPeriod,
      endedAt: endedAt ?? this.endedAt,
    );
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  @override
  List<Object?> get props => [
    id,
    debtorId,
    oweType,
    amount,
    description,
    rule,
    lastGeneratedPeriod,
    endedAt,
  ];
}

/// What one run creates for a recurrence: the [records] now due, and the
/// [recurrence] with its cursor moved past them.
class RecurrenceGeneration extends Equatable {
  final RecurringOweRecord recurrence;
  final List<OweRecord> records;

  const RecurrenceGeneration({required this.recurrence, required this.records});

  @override
  List<Object?> get props => [recurrence, records];
}
