part of 'debtor_bloc.dart';

sealed class DebtorEvent extends Equatable {
  const DebtorEvent();

  @override
  List<Object?> get props => [];
}

class DebtorPageInitialized extends DebtorEvent {
  final Debtor debtor;

  const DebtorPageInitialized({required this.debtor});

  @override
  List<Object?> get props => [debtor];
}

class DebtorMonetaryRecordHistoryLoadRequested extends DebtorEvent {}

/// Recurring records were created in the background, so the person's balance
/// and history on screen are out of date.
class DebtorRefreshRequested extends DebtorEvent {
  const DebtorRefreshRequested();
}

/// The user tapped an older month of the history: a collapsed one expands,
/// an expanded one collapses.
class DebtorHistoryMonthToggled extends DebtorEvent {
  final YearMonth month;

  const DebtorHistoryMonthToggled({required this.month});

  @override
  List<Object?> get props => [month];
}

class DebtorRemoveMonetaryRecordRequested extends DebtorEvent {
  final MonetaryRecord monetaryRecord;

  const DebtorRemoveMonetaryRecordRequested({required this.monetaryRecord});

  @override
  List<Object?> get props => [monetaryRecord];
}
