import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';

/// Saves, edits and removes records, moving the person's stored balance in
/// the same transaction.
///
/// The balance moves by what the record changes, added to the stored total,
/// never overwritten with a total computed in memory: recurring records are
/// created in the background (`GenerateDueRecurringRecords`), so a [Debtor]
/// loaded before them would otherwise erase them. [Debtor.totalDebt] of the
/// `recordDebtor` passed in is not written; it only says whose balance moves.
abstract class MonetaryRecordRepository {
  /// Saves [monetaryRecord] with [recordDebtor]'s new balance, and returns
  /// the record's id: a new one for a new record, or the record's own when
  /// it has one (a deleted record put back).
  Future<Either<Failure, int>> addMonetaryRecordAndUpdateDebtor(
    MonetaryRecord monetaryRecord,
    Debtor recordDebtor,
  );

  /// Replaces [oldMonetaryRecord] with [monetaryRecord]: the balance loses
  /// what the old one added and gains what the new one adds.
  Future<Either<Failure, void>> editMonetaryRecordAndUpdateDebtor(
    MonetaryRecord monetaryRecord,
    MonetaryRecord oldMonetaryRecord,
    Debtor recordDebtor,
  );
  Future<Either<Failure, void>> removeMonetaryRecordAndUpdateDebtor(
    MonetaryRecord monetaryRecord,
    Debtor recordDebtor,
  );
  Future<Either<Failure, List<MonetaryRecord>>> loadDebtorMonetaryRecordHistory(
    Debtor debtor,
  );

  /// The method of the payment with the latest date, from anyone; null
  /// before the first payment.
  Future<Either<Failure, PaymentMethod?>> loadLastPaymentMethod();
}
