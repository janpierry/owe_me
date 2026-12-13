import 'package:equatable/equatable.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';

/// A change to the favorites that a step of the record flow announces in a
/// snackbar with "Desfazer": the description step's star and "Editar", and
/// the review step's star.
sealed class FavoriteChange extends Equatable {
  final FavoriteDescription favorite;

  const FavoriteChange(this.favorite);

  @override
  List<Object?> get props => [favorite];
}

/// [favorite] was saved, with its new id. Undoing removes it.
final class FavoriteSaved extends FavoriteChange {
  const FavoriteSaved(super.favorite);
}

/// [favorite] was removed from [index] of the list. Undoing saves it again,
/// back in its place.
final class FavoriteRemoved extends FavoriteChange {
  final int index;

  const FavoriteRemoved(super.favorite, {required this.index});

  @override
  List<Object?> get props => [favorite, index];
}

/// Which change to the favorites could not be saved.
enum FavoriteChangeError { save, remove }
