part of 'debtor_bloc.dart';

sealed class DebtorState extends Equatable {
  const DebtorState();

  @override
  List<Object> get props => [];
}

abstract class DebtorPageState extends DebtorState {
  const DebtorPageState();
}

final class DebtorPageInitial extends DebtorPageState {
  const DebtorPageInitial();
}

final class DebtorPageLoading extends DebtorPageState {
  const DebtorPageLoading();
}

final class DebtorPageLoaded extends DebtorPageState {
  final Debtor debtor;

  const DebtorPageLoaded({required this.debtor});

  @override
  List<Object> get props => [debtor];
}

final class DebtorMonetaryRecordHistoryState extends DebtorState {
  const DebtorMonetaryRecordHistoryState();
}

final class DebtorMonetaryRecordHistoryInitial
    extends DebtorMonetaryRecordHistoryState {}

final class DebtorMonetaryRecordHistoryLoading
    extends DebtorMonetaryRecordHistoryState {}

final class DebtorMonetaryRecordHistoryLoaded
    extends DebtorMonetaryRecordHistoryState {
  final List<MonetaryRecord> monetaryRecordHistory;
  final Debtor debtor;

  /// The older months the user expanded. The current and previous months
  /// are always open, so they are never here.
  final Set<YearMonth> expandedMonths;

  /// The person's recurrences, active and ended: the records they made say
  /// how they repeat, and the "Repetições" entry shows when there is any.
  final List<RecurringOweRecord> recurrences;

  const DebtorMonetaryRecordHistoryLoaded({
    required this.monetaryRecordHistory,
    required this.debtor,
    this.expandedMonths = const {},
    this.recurrences = const [],
  });

  @override
  List<Object> get props => [
    monetaryRecordHistory,
    debtor,
    expandedMonths,
    recurrences,
  ];
}

/// No records. The person may still have recurrences, whose records were
/// all deleted.
final class DebtorMonetaryRecordHistoryEmpty
    extends DebtorMonetaryRecordHistoryState {
  final List<RecurringOweRecord> recurrences;

  const DebtorMonetaryRecordHistoryEmpty({this.recurrences = const []});

  @override
  List<Object> get props => [recurrences];
}

final class DebtorMonetaryRecordHistoryError
    extends DebtorMonetaryRecordHistoryState {
  final String message;

  const DebtorMonetaryRecordHistoryError({required this.message});

  @override
  List<Object> get props => [message];
}

abstract class DebtorRemoveMonetaryRecordState extends DebtorState {
  const DebtorRemoveMonetaryRecordState();
}

final class DebtorRemoveMonetaryRecordInProgress
    extends DebtorRemoveMonetaryRecordState {}

final class DebtorRemoveMonetaryRecordSuccess
    extends DebtorRemoveMonetaryRecordState {
  final Debtor updatedDebtor;

  const DebtorRemoveMonetaryRecordSuccess({required this.updatedDebtor});

  @override
  List<Object> get props => [updatedDebtor];
}

final class DebtorRemoveMonetaryRecordError
    extends DebtorRemoveMonetaryRecordState {
  final String message;

  const DebtorRemoveMonetaryRecordError({required this.message});

  @override
  List<Object> get props => [message];
}
