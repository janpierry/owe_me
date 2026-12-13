import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';
import 'package:owe_me/src/domain/repositories/favorite_description_repository.dart';

/// Takes a saved description out of a person's favorites. The records that
/// use its text don't change.
class RemoveFavoriteDescription {
  final FavoriteDescriptionRepository _repository;

  RemoveFavoriteDescription({required this._repository});

  Future<Either<Failure, void>> call(FavoriteDescription favoriteDescription) {
    return _repository.removeFavoriteDescription(favoriteDescription);
  }
}
