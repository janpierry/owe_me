import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/exceptions/mapping_exceptions.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/error/failures/mapping_failures.dart';
import 'package:owe_me/src/data/adapters/monetary_record_adapter.dart';
import 'package:owe_me/src/data/adapters/payment_record_adapter.dart';
import 'package:owe_me/src/data/data_sources/monetary_record_data_source.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/repositories/monetary_record_repository.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';

class MonetaryRecordRepositoryImpl implements MonetaryRecordRepository {
  final MonetaryRecordDataSource _monetaryRecordDataSource;

  const MonetaryRecordRepositoryImpl({required this._monetaryRecordDataSource});

  @override
  Future<Either<Failure, int>> addMonetaryRecordAndUpdateDebtor(
    MonetaryRecord monetaryRecord,
    Debtor recordDebtor,
  ) async {
    try {
      final debtorId = recordDebtor.id;
      if (debtorId == null) {
        return const Left(DebtorIdNotFoundFailure('Debtor ID cannot be null'));
      }
      final monetaryRecordModel = MonetaryRecordAdapter.toModel(
        entity: monetaryRecord,
        debtorId: debtorId,
      );
      final id = await _monetaryRecordDataSource
          .insertMonetaryRecordAndUpdateDebtor(
            monetaryRecordModel,
            monetaryRecord.applyAmountToTotalDebt(Money.zero).cents,
          );
      return Right(id);
    } on Exception catch (e) {
      //TODO: handle specific Failures
      return Left(DefaultFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> editMonetaryRecordAndUpdateDebtor(
    MonetaryRecord monetaryRecord,
    MonetaryRecord oldMonetaryRecord,
    Debtor recordDebtor,
  ) async {
    try {
      final debtorId = recordDebtor.id;
      if (debtorId == null) {
        return const Left(DebtorIdNotFoundFailure('Debtor ID cannot be null'));
      }
      final monetaryRecordModel = MonetaryRecordAdapter.toModel(
        entity: monetaryRecord,
        debtorId: debtorId,
      );
      await _monetaryRecordDataSource.updateMonetaryRecordAndUpdateDebtor(
        monetaryRecordModel,
        monetaryRecord
            .applyAmountToTotalDebt(
              oldMonetaryRecord.revertAmountFromTotalDebt(Money.zero),
            )
            .cents,
      );
      return const Right(null);
    } on Exception catch (e) {
      //TODO: handle specific Failures
      return Left(DefaultFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> removeMonetaryRecordAndUpdateDebtor(
    MonetaryRecord monetaryRecord,
    Debtor recordDebtor,
  ) async {
    try {
      final debtorId = recordDebtor.id;
      if (debtorId == null) {
        return const Left(DebtorIdNotFoundFailure('Debtor ID cannot be null'));
      }
      final monetaryRecordModel = MonetaryRecordAdapter.toModel(
        entity: monetaryRecord,
        debtorId: debtorId,
      );
      await _monetaryRecordDataSource.deleteMonetaryRecordAndUpdateDebtor(
        monetaryRecordModel,
        monetaryRecord.revertAmountFromTotalDebt(Money.zero).cents,
      );
      return const Right(null);
    } on Exception catch (e) {
      //TODO: handle specific Failures
      return Left(DefaultFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<MonetaryRecord>>> loadDebtorMonetaryRecordHistory(
    Debtor debtor,
  ) async {
    try {
      final debtorId = debtor.id;
      if (debtorId == null) {
        return const Left(DebtorIdNotFoundFailure('Debtor ID cannot be null'));
      }

      final monetaryRecordModels = await _monetaryRecordDataSource
          .queryMonetaryRecordsByDebtorId(debtorId);

      final monetaryRecords = monetaryRecordModels.map((monetaryRecordModel) {
        return MonetaryRecordAdapter.toEntity(monetaryRecordModel);
      }).toList()..sort((a, b) => b.date.compareTo(a.date));

      return Right(monetaryRecords);
    } on DataIntegrityException catch (e) {
      //TODO handle this
      return Left(DataIntegrityFailure(e.message));
    } on Exception catch (e) {
      //TODO: handle specific Failures
      return Left(DefaultFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PaymentMethod?>> loadLastPaymentMethod() async {
    try {
      final model = await _monetaryRecordDataSource.queryLatestPaymentRecord();
      if (model == null) return const Right(null);
      return Right(PaymentRecordAdapter.toEntity(model).paymentMethod);
    } on DataIntegrityException catch (e) {
      return Left(DataIntegrityFailure(e.message));
    } on Exception catch (e) {
      return Left(DefaultFailure(e.toString()));
    }
  }
}
