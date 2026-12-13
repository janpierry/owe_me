import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';

abstract class RecurringOweRecordRepository {
  /// Saves a new recurrence and the records already due for it, linked to it,
  /// and adds those records to the person's balance, in one transaction.
  /// Returns the saved recurrence, with its id.
  Future<Either<Failure, RecurringOweRecord>> addRecurringOweRecord(
    RecurrenceGeneration firstGeneration,
  );

  /// Saves the new terms (amount, description, day and limit) of a recurrence.
  /// The cursor and the end date are left as stored.
  Future<Either<Failure, void>> editRecurringOweRecord(
    RecurringOweRecord recurrence,
  );

  /// Saves the end date of an ended recurrence.
  Future<Either<Failure, void>> endRecurringOweRecord(
    RecurringOweRecord recurrence,
  );

  Future<Either<Failure, List<RecurringOweRecord>>>
  loadDebtorRecurringOweRecords(Debtor debtor);

  /// Every recurrence not ended yet, across all people.
  Future<Either<Failure, List<RecurringOweRecord>>>
  loadUnendedRecurringOweRecords();

  /// Saves the due records of every generation, adds them to their person's
  /// balance and moves each cursor forward, in one transaction. A record whose
  /// month already exists for its recurrence is skipped, so a repeated or
  /// concurrent run saves nothing twice. Returns how many records were saved.
  Future<Either<Failure, int>> saveGeneratedRecords(
    List<RecurrenceGeneration> generations,
  );
}
