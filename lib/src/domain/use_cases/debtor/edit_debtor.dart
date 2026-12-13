import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/failures/debtor_failures.dart';
import 'package:owe_me/src/domain/repositories/debtor_repository.dart';

class EditDebtor {
  final DebtorRepository _repository;

  EditDebtor({required this._repository});

  /// Saves [debtor], or fails with [DebtorNicknameAlreadyExistsFailure] when
  /// another person already has its nickname (#44). Keeping their own
  /// nickname, or changing only its case, is not a clash.
  Future<Either<Failure, void>> call({required Debtor debtor}) async {
    final nicknameCheck = await _repository.nicknameExists(
      debtor.nickname,
      excludingId: debtor.id,
    );
    return nicknameCheck.fold((failure) async => Left(failure), (
      isTaken,
    ) async {
      if (isTaken) return const Left(DebtorNicknameAlreadyExistsFailure());
      return _repository.editDebtor(debtor);
    });
  }
}
