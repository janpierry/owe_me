import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';

abstract class MonetaryRecordRepository {
  Future<Either<Failure, void>> addMonetaryRecordAndUpdateDebtor(
    MonetaryRecord monetaryRecord,
    Debtor recordDebtor,
  );
  Future<Either<Failure, void>> editMonetaryRecordAndUpdateDebtor(
    MonetaryRecord monetaryRecord,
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
