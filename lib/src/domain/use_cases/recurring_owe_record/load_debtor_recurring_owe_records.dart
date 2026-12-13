import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/repositories/recurring_owe_record_repository.dart';

class LoadDebtorRecurringOweRecords {
  final RecurringOweRecordRepository _repository;

  LoadDebtorRecurringOweRecords({required this._repository});

  /// Every recurrence of [debtor], active and ended, oldest first.
  Future<Either<Failure, List<RecurringOweRecord>>> call(Debtor debtor) async {
    return await _repository.loadDebtorRecurringOweRecords(debtor);
  }
}
