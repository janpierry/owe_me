import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/exceptions/mapping_exceptions.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/error/failures/mapping_failures.dart';
import 'package:owe_me/src/data/adapters/owe_record_adapter.dart';
import 'package:owe_me/src/data/adapters/recurring_owe_record_adapter.dart';
import 'package:owe_me/src/data/data_sources/recurring_owe_record_data_source.dart';
import 'package:owe_me/src/data/models/recurrence_generation_model.dart';
import 'package:owe_me/src/data/models/recurring_owe_record_model.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/failures/recurring_owe_record_failures.dart';
import 'package:owe_me/src/domain/repositories/recurring_owe_record_repository.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';

class RecurringOweRecordRepositoryImpl implements RecurringOweRecordRepository {
  final RecurringOweRecordDataSource _recurringOweRecordDataSource;

  const RecurringOweRecordRepositoryImpl({
    required this._recurringOweRecordDataSource,
  });

  @override
  Future<Either<Failure, RecurringOweRecord>> addRecurringOweRecord(
    RecurrenceGeneration firstGeneration,
  ) async {
    try {
      final recurrenceId = await _recurringOweRecordDataSource
          .insertRecurrenceWithRecords(_toGenerationModel(firstGeneration));
      return firstGeneration.recurrence.copyWith(id: recurrenceId);
    } on Exception catch (e) {
      //TODO: handle specific Failures
      return Left(DefaultFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> editRecurringOweRecord(
    RecurringOweRecord recurrence,
  ) async {
    if (recurrence.id == null) {
      return const Left(RecurringOweRecordIdNotFoundFailure());
    }
    try {
      await _recurringOweRecordDataSource.updateRecurrenceTerms(
        RecurringOweRecordAdapter.toModel(recurrence),
      );
      return const Right(null);
    } on Exception catch (e) {
      //TODO: handle specific Failures
      return Left(DefaultFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> endRecurringOweRecord(
    RecurringOweRecord recurrence,
  ) async {
    if (recurrence.id == null) {
      return const Left(RecurringOweRecordIdNotFoundFailure());
    }
    try {
      await _recurringOweRecordDataSource.updateRecurrenceEnd(
        RecurringOweRecordAdapter.toModel(recurrence),
      );
      return const Right(null);
    } on Exception catch (e) {
      //TODO: handle specific Failures
      return Left(DefaultFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<RecurringOweRecord>>>
  loadDebtorRecurringOweRecords(Debtor debtor) async {
    final debtorId = debtor.id;
    if (debtorId == null) {
      return const Left(DebtorIdNotFoundFailure('Debtor ID cannot be null'));
    }
    return _load(
      () => _recurringOweRecordDataSource.queryRecurrencesByDebtorId(debtorId),
    );
  }

  @override
  Future<Either<Failure, List<RecurringOweRecord>>>
  loadUnendedRecurringOweRecords() {
    return _load(_recurringOweRecordDataSource.queryUnendedRecurrences);
  }

  @override
  Future<Either<Failure, int>> saveGeneratedRecords(
    List<RecurrenceGeneration> generations,
  ) async {
    if (generations.any((generation) => generation.recurrence.id == null)) {
      return const Left(RecurringOweRecordIdNotFoundFailure());
    }
    try {
      final insertedCount = await _recurringOweRecordDataSource
          .insertGeneratedRecords(generations.map(_toGenerationModel).toList());
      return Right(insertedCount);
    } on Exception catch (e) {
      //TODO: handle specific Failures
      return Left(DefaultFailure(e.toString()));
    }
  }

  Future<Either<Failure, List<RecurringOweRecord>>> _load(
    Future<List<RecurringOweRecordModel>> Function() query,
  ) async {
    try {
      final models = await query();
      return Right(models.map(RecurringOweRecordAdapter.toEntity).toList());
    } on DataIntegrityException catch (e) {
      return Left(DataIntegrityFailure(e.message));
    } on Exception catch (e) {
      //TODO: handle specific Failures
      return Left(DefaultFailure(e.toString()));
    }
  }

  RecurrenceGenerationModel _toGenerationModel(
    RecurrenceGeneration generation,
  ) {
    final recurrence = generation.recurrence;
    return RecurrenceGenerationModel(
      recurrence: RecurringOweRecordAdapter.toModel(recurrence),
      records: generation.records.map((record) {
        return GeneratedOweRecordModel(
          record: OweRecordAdapter.toModel(
            entity: record,
            debtorId: recurrence.debtorId,
          ),
          // What the record does to a zero balance is exactly what it adds to
          // any balance: the domain decides the sign (debt +, credit -).
          balanceDeltaInCents: record.applyAmountToTotalDebt(Money.zero).cents,
        );
      }).toList(),
    );
  }
}
