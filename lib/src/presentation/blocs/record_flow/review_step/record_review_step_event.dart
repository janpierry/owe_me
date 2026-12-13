part of 'record_review_step_bloc.dart';

sealed class RecordReviewStepEvent extends Equatable {
  const RecordReviewStepEvent();

  @override
  List<Object?> get props => [];
}

/// The step opened: load what it starts with. A debt or credit loads the
/// person's favorites; a new payment, the last method used.
final class RecordReviewStepOpened extends RecordReviewStepEvent {
  const RecordReviewStepOpened();
}

/// The step came back from a step that may have changed the person, the
/// type or the favorites: load the person's favorites of this type, for the
/// star. A payment has none.
final class RecordReviewStepFavoritesRequested extends RecordReviewStepEvent {
  const RecordReviewStepFavoritesRequested();
}

/// A segment of a payment's "Como": Pix or Dinheiro.
final class RecordReviewStepPaymentMethodSelected
    extends RecordReviewStepEvent {
  final PaymentMethod method;

  const RecordReviewStepPaymentMethodSelected({required this.method});

  @override
  List<Object?> get props => [method];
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

/// Back from the description step of a debt or credit, reached through the
/// description row: the new [description], or null for none.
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

/// "Pronto" in the "Repetir" sheet, with the choice made there
/// (`AnotarRepeticao`).
final class RecordReviewStepRepetitionChosen extends RecordReviewStepEvent {
  final RecordRepetition repetition;

  const RecordReviewStepRepetitionChosen({required this.repetition});

  @override
  List<Object?> get props => [repetition];
}

/// "Anotar", or "Salvar alterações" when editing.
final class RecordReviewStepSaveRequested extends RecordReviewStepEvent {
  const RecordReviewStepSaveRequested();
}

/// The recurrence the edited record came from was saved or ended from the
/// review's note: the note reads it as it is now.
final class RecordReviewStepSourceRecurrenceEdited
    extends RecordReviewStepEvent {
  final RecurringOweRecord recurrence;

  const RecordReviewStepSourceRecurrenceEdited({required this.recurrence});

  @override
  List<Object?> get props => [recurrence];
}

/// "Excluir", beside "Salvar alterações" when editing.
final class RecordReviewStepDeleteRequested extends RecordReviewStepEvent {
  const RecordReviewStepDeleteRequested();
}
