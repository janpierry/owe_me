part of 'recurring_records_bloc.dart';

sealed class RecurringRecordsEvent extends Equatable {
  const RecurringRecordsEvent();

  @override
  List<Object?> get props => [];
}

/// Loads the person's recurrences: on opening, back from editing one, and
/// after records were created in the background.
final class RecurringRecordsLoadRequested extends RecurringRecordsEvent {
  const RecurringRecordsLoadRequested();
}
