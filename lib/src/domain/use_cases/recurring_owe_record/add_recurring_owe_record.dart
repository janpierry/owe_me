import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/repositories/recurring_owe_record_repository.dart';
import 'package:owe_me/src/domain/validation/rules/recurrence_rules.dart';

class AddRecurringOweRecord {
  final RecurringOweRecordRepository _repository;

  AddRecurringOweRecord({required this._repository});

  /// Starts a recurrence from [firstRecord], the record being added now: it
  /// repeats every month on that record's day, for [occurrences] months or
  /// with no end (`null`).
  ///
  /// Like adding a single record, [firstRecord] is saved right away. Dated
  /// today, it keeps its time, as a single record does, so it sorts with the
  /// records saved earlier today; the months after it start at midnight.
  /// When it's dated in an earlier month, every month since is created too.
  /// All of it in one transaction. Returns [recordDebtor] with those records
  /// added to the balance.
  Future<Either<Failure, Debtor>> call({
    required OweRecord firstRecord,
    required Debtor recordDebtor,
    required int? occurrences,
    required DateTime today,
  }) async {
    final debtorId = recordDebtor.id;
    if (debtorId == null) {
      return const Left(DebtorIdNotFoundFailure('Debtor ID cannot be null'));
    }

    final startDateFailure = RecurrenceRules.validateStartDate(
      startDate: firstRecord.date,
      today: today,
    );
    if (startDateFailure != null) {
      return Left(startDateFailure);
    }

    return RecurringOweRecord.startingWith(
      firstRecord: firstRecord,
      debtorId: debtorId,
      occurrences: occurrences,
    ).fold(
      (failure) async => Left(failure),
      (recurrence) => recurrence
          .generateDue(today)
          .fold(
            (failure) async => Left(failure),
            (generation) =>
                _keepingTimeOfToday(generation, firstRecord, today).fold(
                  (failure) async => Left(failure),
                  (generation) => _save(generation, recordDebtor),
                ),
          ),
    );
  }

  /// [generation] with its first record at [firstRecord]'s time when that is
  /// today. The recurrence creates every record at the start of its day.
  Either<Failure, RecurrenceGeneration> _keepingTimeOfToday(
    RecurrenceGeneration generation,
    OweRecord firstRecord,
    DateTime today,
  ) {
    final date = firstRecord.date;
    final isToday =
        date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
    if (!isToday) {
      return Right(generation);
    }
    final startPeriod = generation.recurrence.rule.startPeriod;
    final records = <OweRecord>[];
    for (final record in generation.records) {
      if (record.recurrencePeriod != startPeriod) {
        records.add(record);
        continue;
      }
      switch (record.copyWith(date: firstRecord.date)) {
        case Left(:final value):
          return Left(value);
        case Right(:final value):
          records.add(value);
      }
    }
    return Right(
      RecurrenceGeneration(recurrence: generation.recurrence, records: records),
    );
  }

  Future<Either<Failure, Debtor>> _save(
    RecurrenceGeneration generation,
    Debtor recordDebtor,
  ) async {
    // Computed before saving, so a failure here leaves nothing half-saved.
    return _withRecordsAdded(recordDebtor, generation.records).fold(
      (failure) async => Left(failure),
      (updatedDebtor) async {
        final result = await _repository.addRecurringOweRecord(generation);
        return result.map((_) => updatedDebtor);
      },
    );
  }

  Either<Failure, Debtor> _withRecordsAdded(
    Debtor debtor,
    List<OweRecord> records,
  ) {
    var updatedDebtor = debtor;
    for (final record in records) {
      switch (updatedDebtor.withMonetaryRecordAdded(record)) {
        case Left(:final value):
          return Left(value);
        case Right(:final value):
          updatedDebtor = value;
      }
    }
    return Right(updatedDebtor);
  }
}
