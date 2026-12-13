part of 'record_description_step_bloc.dart';

sealed class RecordDescriptionStepEvent extends Equatable {
  const RecordDescriptionStepEvent();

  @override
  List<Object?> get props => [];
}

/// The step opened: load the person's favorites.
final class RecordDescriptionStepFavoritesRequested
    extends RecordDescriptionStepEvent {
  const RecordDescriptionStepFavoritesRequested();
}

/// The description field changed. It also filters the favorites.
final class RecordDescriptionStepDescriptionChanged
    extends RecordDescriptionStepEvent {
  final String description;

  const RecordDescriptionStepDescriptionChanged({required this.description});

  @override
  List<Object?> get props => [description];
}

/// A favorite chip was tapped: it becomes the description, and the step
/// stays for more typing (#88).
final class RecordDescriptionStepFavoriteSelected
    extends RecordDescriptionStepEvent {
  final FavoriteDescription favorite;

  const RecordDescriptionStepFavoriteSelected({required this.favorite});

  @override
  List<Object?> get props => [favorite];
}

/// The star beside the field was tapped: saves the text as a favorite, or
/// takes it out when it already is one.
final class RecordDescriptionStepStarPressed
    extends RecordDescriptionStepEvent {
  const RecordDescriptionStepStarPressed();
}

/// "Editar" ([isEditing] true) or "Concluir" (false) in the favorites'
/// header.
final class RecordDescriptionStepEditingChanged
    extends RecordDescriptionStepEvent {
  final bool isEditing;

  const RecordDescriptionStepEditingChanged({required this.isEditing});

  @override
  List<Object?> get props => [isEditing];
}

/// The ✕ of a chip, while editing the favorites.
final class RecordDescriptionStepFavoriteRemoved
    extends RecordDescriptionStepEvent {
  final FavoriteDescription favorite;

  const RecordDescriptionStepFavoriteRemoved({required this.favorite});

  @override
  List<Object?> get props => [favorite];
}

/// "Desfazer" in the snackbar of [change].
final class RecordDescriptionStepUndoRequested
    extends RecordDescriptionStepEvent {
  final FavoriteChange change;

  const RecordDescriptionStepUndoRequested({required this.change});

  @override
  List<Object?> get props => [change];
}

/// "Continuar", or the keyboard's ✓.
final class RecordDescriptionStepContinueRequested
    extends RecordDescriptionStepEvent {
  const RecordDescriptionStepContinueRequested();
}
