import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/repositories/recurring_owe_record_repository.dart';

class EndRecurringOweRecord {
  final RecurringOweRecordRepository _repository;

  EndRecurringOweRecord({required this._repository});

  /// Ends [recurrence] on [today]: it stops creating records, and the ones
  /// already created stay.
  Future<Either<Failure, RecurringOweRecord>> call({
    required RecurringOweRecord recurrence,
    required DateTime today,
  }) async {
    return recurrence.end(today).fold((failure) async => Left(failure), (
      ended,
    ) async {
      final result = await _repository.endRecurringOweRecord(ended);
      return result.map((_) => ended);
    });
  }
}
