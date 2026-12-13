import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/failures/debtor_failures.dart';
import 'package:owe_me/src/domain/repositories/debtor_repository.dart';

class AddDebtor {
  final DebtorRepository _repository;

  AddDebtor({required this._repository});

  /// Saves [debtor] and returns it with its new id, or fails with
  /// [DebtorNicknameAlreadyExistsFailure] when another person already has its
  /// nickname (#44).
  Future<Either<Failure, Debtor>> call({required Debtor debtor}) async {
    final nicknameCheck = await _repository.nicknameExists(debtor.nickname);
    return nicknameCheck.fold((failure) async => Left(failure), (
      isTaken,
    ) async {
      if (isTaken) return const Left(DebtorNicknameAlreadyExistsFailure());
      return _repository.addDebtor(debtor);
    });
  }
}
