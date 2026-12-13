import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';

abstract class DebtorRepository {
  Future<Either<Failure, List<Debtor>>> loadAllDebtors();
  Future<Either<Failure, Debtor>> addDebtor(Debtor debtor);
  Future<Either<Failure, void>> editDebtor(Debtor debtor);
  Future<Either<Failure, void>> removeDebtor(Debtor debtor);

  /// Whether a saved debtor already has [nickname], compared as
  /// `Debtor.nicknamesMatch` does (ignoring case and surrounding spaces).
  /// [excludingId] leaves that debtor out, so renaming a person to their own
  /// nickname is not a clash.
  Future<Either<Failure, bool>> nicknameExists(
    String nickname, {
    int? excludingId,
  });
}
