import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/repositories/monetary_record_repository.dart';

/// What adding a record saved: the record, with the id it was saved under,
/// and its person, with the new balance.
typedef AddedMonetaryRecord = ({MonetaryRecord record, Debtor debtor});

/// Saves a record and its person's new balance.
///
/// A new record has no id and gets one. A record that already has an id, as
/// a deleted record put back by "Desfazer", is saved under it, exactly as it
/// was.
class AddMonetaryRecordAndUpdateDebtor {
  final MonetaryRecordRepository _repository;

  AddMonetaryRecordAndUpdateDebtor({required this._repository});

  Future<Either<Failure, AddedMonetaryRecord>> call({
    required MonetaryRecord monetaryRecord,
    required Debtor recordDebtor,
  }) async {
    return recordDebtor.withMonetaryRecordAdded(monetaryRecord).fold(
      (failure) async => Left(failure),
      (debtorWithUpdatedDebt) async {
        final result = await _repository.addMonetaryRecordAndUpdateDebtor(
          monetaryRecord,
          debtorWithUpdatedDebt,
        );
        return result.fold(
          (failure) => Left(failure),
          (id) => Right((
            record: monetaryRecord.withId(id),
            debtor: debtorWithUpdatedDebt,
          )),
        );
      },
    );
  }
}
