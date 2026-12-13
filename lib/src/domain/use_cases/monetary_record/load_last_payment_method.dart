import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/repositories/monetary_record_repository.dart';

/// The method of the latest payment, from anyone, so a new payment starts on
/// it (#45). Null before the first payment.
class LoadLastPaymentMethod {
  final MonetaryRecordRepository _repository;

  LoadLastPaymentMethod({required this._repository});

  Future<Either<Failure, PaymentMethod?>> call() {
    return _repository.loadLastPaymentMethod();
  }
}
