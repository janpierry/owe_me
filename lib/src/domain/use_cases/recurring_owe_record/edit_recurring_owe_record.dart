import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/repositories/recurring_owe_record_repository.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';

class EditRecurringOweRecord {
  final RecurringOweRecordRepository _repository;

  EditRecurringOweRecord({required this._repository});

  /// Changes the terms of [recurrence] for the months not created yet. The
  /// records already created keep their amount and date, because past months
  /// are usually settled already. A limit ([occurrences]) below what was
  /// already created ends the recurrence right away.
  Future<Either<Failure, RecurringOweRecord>> call({
    required RecurringOweRecord recurrence,
    required RecordAmount amount,
    required String? description,
    required int dayOfMonth,
    required int? occurrences,
  }) async {
    return recurrence
        .edit(
          amount: amount,
          description: description,
          dayOfMonth: dayOfMonth,
          occurrences: occurrences,
        )
        .fold((failure) async => Left(failure), (edited) async {
          final result = await _repository.editRecurringOweRecord(edited);
          return result.map((_) => edited);
        });
  }
}
