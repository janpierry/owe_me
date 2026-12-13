part of 'home_debtors_bloc.dart';

sealed class HomeDebtorsState extends Equatable {
  const HomeDebtorsState();

  @override
  List<Object> get props => [];
}

final class HomeDebtorsInitial extends HomeDebtorsState {}

final class HomeDebtorsLoading extends HomeDebtorsState {}

final class HomeDebtorsLoaded extends HomeDebtorsState {
  /// Everyone, in the order the Home lists them: who owes you, from the
  /// largest balance; whom you owe, from the largest debt; then the settled.
  final List<Debtor> debtors;

  /// The card's totals over [debtors].
  final HomeSummary summary;

  const HomeDebtorsLoaded({required this.debtors, required this.summary});

  @override
  List<Object> get props => [debtors, summary];
}

final class HomeDebtorsError extends HomeDebtorsState {}

/// "Desfazer" could not delete the record just saved. Home says so, and the
/// bloc goes back to the state it was in.
final class HomeRecordUndoFailed extends HomeDebtorsState {}
