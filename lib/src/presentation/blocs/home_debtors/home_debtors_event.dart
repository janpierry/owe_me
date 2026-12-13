part of 'home_debtors_bloc.dart';

sealed class HomeDebtorsEvent extends Equatable {
  const HomeDebtorsEvent();

  @override
  List<Object> get props => [];
}

/// Loads the people: on opening, on "Tentar de novo", and on coming back to
/// Home, when a record may have changed someone's balance.
class HomeLoadDebtorsRequested extends HomeDebtorsEvent {}

/// The "Nova pessoa" sheet saved [debtor]: Home lists them without reloading.
class HomeDebtorAdded extends HomeDebtorsEvent {
  final Debtor debtor;

  const HomeDebtorAdded({required this.debtor});

  @override
  List<Object> get props => [debtor];
}

/// "Desfazer" in the snackbar of [saved], a record saved from Home: it is
/// deleted, and the balance goes back.
class HomeRecordSaveUndoRequested extends HomeDebtorsEvent {
  final RecordAdded saved;

  const HomeRecordSaveUndoRequested({required this.saved});

  @override
  List<Object> get props => [saved];
}
