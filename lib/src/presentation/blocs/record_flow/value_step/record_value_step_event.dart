part of 'record_value_step_bloc.dart';

sealed class RecordValueStepEvent extends Equatable {
  const RecordValueStepEvent();

  @override
  List<Object?> get props => [];
}

/// The step opened: load the people for the chips.
final class RecordValueStepLoadDebtorsRequested extends RecordValueStepEvent {
  const RecordValueStepLoadDebtorsRequested();
}

/// A type button was tapped.
final class RecordValueStepKindChanged extends RecordValueStepEvent {
  final RecordKind kind;

  const RecordValueStepKindChanged({required this.kind});

  @override
  List<Object?> get props => [kind];
}

/// The amount field changed.
final class RecordValueStepAmountChanged extends RecordValueStepEvent {
  final Money amount;

  const RecordValueStepAmountChanged({required this.amount});

  @override
  List<Object?> get props => [amount];
}

/// The "Tudo" chip of a payment: the amount becomes the person's whole
/// balance.
final class RecordValueStepWholeBalanceSelected extends RecordValueStepEvent {
  const RecordValueStepWholeBalanceSelected();
}

/// A person chip was tapped.
final class RecordValueStepDebtorSelected extends RecordValueStepEvent {
  final Debtor debtor;

  const RecordValueStepDebtorSelected({required this.debtor});

  @override
  List<Object?> get props => [debtor];
}

/// The "Nova pessoa" sheet saved [debtor], or picked the person who already
/// has the typed nickname: they join the chips, selected.
final class RecordValueStepPersonAdded extends RecordValueStepEvent {
  final Debtor debtor;

  const RecordValueStepPersonAdded({required this.debtor});

  @override
  List<Object?> get props => [debtor];
}

/// The new person's name changed, in the first record (`PrimeiraAnotacao`).
final class RecordValueStepNewPersonNameChanged extends RecordValueStepEvent {
  final String name;

  const RecordValueStepNewPersonNameChanged({required this.name});

  @override
  List<Object?> get props => [name];
}

/// "Continuar", or the keyboard's ✓.
final class RecordValueStepContinueRequested extends RecordValueStepEvent {
  const RecordValueStepContinueRequested();
}
