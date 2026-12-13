part of 'record_review_step_bloc.dart';

sealed class RecordReviewStepEvent extends Equatable {
  const RecordReviewStepEvent();

  @override
  List<Object?> get props => [];
}

/// The step opened, or came back from a step that may have changed the
/// person, the type or the favorites: load the person's favorites of this
/// type, for the star.
final class RecordReviewStepFavoritesRequested extends RecordReviewStepEvent {
  const RecordReviewStepFavoritesRequested();
}

/// The "Hoje" or "Ontem" chip. "Outra data" opens the date picker instead,
/// which reports with [RecordReviewStepDatePicked].
final class RecordReviewStepDateOptionSelected extends RecordReviewStepEvent {
  final RecordDateOption option;

  const RecordReviewStepDateOptionSelected({required this.option});

  @override
  List<Object?> get props => [option];
}

/// A day chosen in the date picker of "Outra data".
final class RecordReviewStepDatePicked extends RecordReviewStepEvent {
  final DateTime date;

  const RecordReviewStepDatePicked({required this.date});

  @override
  List<Object?> get props => [date];
}

/// Back from the first step, reached through the person, type and amount
/// row, with what it now holds.
final class RecordReviewStepValueChanged extends RecordReviewStepEvent {
  final RecordValueStepResult result;

  const RecordReviewStepValueChanged({required this.result});

  @override
  List<Object?> get props => [result];
}

/// Back from the description step, reached through the description row:
/// the new [description], or null for none.
final class RecordReviewStepDescriptionChanged extends RecordReviewStepEvent {
  final String? description;

  const RecordReviewStepDescriptionChanged({required this.description});

  @override
  List<Object?> get props => [description];
}

/// The star beside the description: saves it as a favorite, or takes it out
/// when it already is one.
final class RecordReviewStepStarPressed extends RecordReviewStepEvent {
  const RecordReviewStepStarPressed();
}

/// "Desfazer" in the snackbar of [change].
final class RecordReviewStepUndoRequested extends RecordReviewStepEvent {
  final FavoriteChange change;

  const RecordReviewStepUndoRequested({required this.change});

  @override
  List<Object?> get props => [change];
}

/// "Anotar", or "Salvar" when editing.
final class RecordReviewStepSaveRequested extends RecordReviewStepEvent {
  const RecordReviewStepSaveRequested();
}
