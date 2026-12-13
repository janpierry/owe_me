import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';

abstract class FavoriteDescriptionRepository {
  /// Saves [favoriteDescription] for [debtor] and returns it with its new id,
  /// so it can be removed again (the "Desfazer" of a new favorite).
  Future<Either<Failure, FavoriteDescription>> addFavoriteDescription(
    FavoriteDescription favoriteDescription,
    Debtor debtor,
  );
  Future<Either<Failure, bool>> isDescriptionInFavorites(
    FavoriteDescription favoriteDescription,
    Debtor debtor,
  );

  /// The person's favorite debts, the ones their debts use most first.
  Future<Either<Failure, List<FavoriteDescription>>> loadDebtorFavoriteDebts(
    Debtor debtor,
  );

  /// The person's favorite credits, the ones their credits use most first.
  Future<Either<Failure, List<FavoriteDescription>>> loadDebtorFavoriteCredits(
    Debtor debtor,
  );

  /// Removes a saved favorite. Records that use its text keep it.
  Future<Either<Failure, void>> removeFavoriteDescription(
    FavoriteDescription favoriteDescription,
  );
}
