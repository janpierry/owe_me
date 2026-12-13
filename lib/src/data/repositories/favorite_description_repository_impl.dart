import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/exceptions/mapping_exceptions.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/error/failures/mapping_failures.dart';
import 'package:owe_me/src/data/data_sources/favorite_description_data_source.dart';
import 'package:owe_me/src/data/adapters/favorite_description_adapter.dart';
import 'package:owe_me/src/data/models/favorite_description_model.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';
import 'package:owe_me/src/domain/repositories/favorite_description_repository.dart';

class FavoriteDescriptionRepositoryImpl
    implements FavoriteDescriptionRepository {
  final FavoriteDescriptionDataSource _favoriteDescriptionDataSource;

  FavoriteDescriptionRepositoryImpl({
    required this._favoriteDescriptionDataSource,
  });

  @override
  Future<Either<Failure, FavoriteDescription>> addFavoriteDescription(
    FavoriteDescription favoriteDescription,
    Debtor debtor,
  ) async {
    try {
      final debtorId = debtor.id;
      if (debtorId == null) {
        return const Left(DebtorIdNotFoundFailure('Debtor ID cannot be null'));
      }
      final favoriteDescriptionModel = FavoriteDescriptionAdapter.toModel(
        entity: favoriteDescription,
        debtorId: debtorId,
      );
      final id = await _favoriteDescriptionDataSource.insertFavoriteDescription(
        favoriteDescriptionModel,
      );
      final saved = FavoriteDescriptionModel(
        id: id,
        debtorId: debtorId,
        description: favoriteDescriptionModel.description,
        favoriteType: favoriteDescriptionModel.favoriteType,
      );
      return Right(FavoriteDescriptionAdapter.toEntity(saved));
    } on DataIntegrityException catch (e) {
      return Left(DataIntegrityFailure(e.message));
    } on Exception catch (e) {
      //TODO: handle specific Failures
      return Left(DefaultFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> isDescriptionInFavorites(
    FavoriteDescription favoriteDescription,
    Debtor debtor,
  ) async {
    final debtorId = debtor.id;
    if (debtorId == null) {
      return const Left(DebtorIdNotFoundFailure('Debtor ID cannot be null'));
    }
    final favoriteDescriptionModel = FavoriteDescriptionAdapter.toModel(
      entity: favoriteDescription,
      debtorId: debtorId,
    );
    try {
      final isInFavorites = await _favoriteDescriptionDataSource
          .queryFavoriteDescriptionExists(favoriteDescriptionModel);
      return Right(isInFavorites);
    } on Exception catch (e) {
      //TODO: handle specific Failures
      return Left(DefaultFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<FavoriteDescription>>> loadDebtorFavoriteDebts(
    Debtor debtor,
  ) async {
    try {
      final debtorId = debtor.id;
      if (debtorId == null) {
        return const Left(DebtorIdNotFoundFailure('Debtor ID cannot be null'));
      }
      final favoriteDescriptionModels = await _favoriteDescriptionDataSource
          .queryFavoriteDebtsByDebtorId(debtorId);

      final favoriteDescriptions = favoriteDescriptionModels.map((
        favoriteDescriptionModel,
      ) {
        return FavoriteDescriptionAdapter.toEntity(favoriteDescriptionModel);
      }).toList();

      return Right(favoriteDescriptions);
    } on DataIntegrityException catch (e) {
      //TODO handle this
      return Left(DataIntegrityFailure(e.message));
    } on Exception catch (e) {
      //TODO: handle specific Failures
      return Left(DefaultFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<FavoriteDescription>>> loadDebtorFavoriteCredits(
    Debtor debtor,
  ) async {
    try {
      final debtorId = debtor.id;
      if (debtorId == null) {
        return const Left(DebtorIdNotFoundFailure('Debtor ID cannot be null'));
      }
      final favoriteDescriptionModels = await _favoriteDescriptionDataSource
          .queryFavoriteCreditsByDebtorId(debtorId);

      final favoriteDescriptions = favoriteDescriptionModels.map((
        favoriteDescriptionModel,
      ) {
        return FavoriteDescriptionAdapter.toEntity(favoriteDescriptionModel);
      }).toList();

      return Right(favoriteDescriptions);
    } on DataIntegrityException catch (e) {
      return Left(DataIntegrityFailure(e.message));
    } on Exception catch (e) {
      //TODO: handle specific Failures
      return Left(DefaultFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> removeFavoriteDescription(
    FavoriteDescription favoriteDescription,
  ) async {
    final id = favoriteDescription.id;
    if (id == null) {
      return const Left(
        DefaultFailure('Only a saved favorite description can be removed'),
      );
    }
    try {
      await _favoriteDescriptionDataSource.deleteFavoriteDescription(id);
      return const Right(null);
    } on Exception catch (e) {
      //TODO: handle specific Failures
      return Left(DefaultFailure(e.toString()));
    }
  }
}
