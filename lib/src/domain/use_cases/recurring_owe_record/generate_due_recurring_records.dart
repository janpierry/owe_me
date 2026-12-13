import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/repositories/recurring_owe_record_repository.dart';

class GenerateDueRecurringRecords {
  final RecurringOweRecordRepository _repository;

  GenerateDueRecurringRecords({required this._repository});

  /// Creates every record due by [today] that doesn't exist yet, for every
  /// recurrence, catching up the months the app wasn't opened, and adds them
  /// to the balances, in one transaction.
  ///
  /// Idempotent: running it again, or twice at the same time, creates nothing
  /// extra. Returns how many records were created.
  Future<Either<Failure, int>> call({required DateTime today}) async {
    final loaded = await _repository.loadUnendedRecurringOweRecords();
    return loaded.fold((failure) async => Left(failure), (recurrences) async {
      final generations = <RecurrenceGeneration>[];
      for (final recurrence in recurrences) {
        switch (recurrence.generateDue(today)) {
          case Left(:final value):
            return Left(value);
          case Right(:final value):
            if (value.records.isNotEmpty) {
              generations.add(value);
            }
        }
      }

      if (generations.isEmpty) {
        return const Right(0);
      }
      return _repository.saveGeneratedRecords(generations);
    });
  }
}
