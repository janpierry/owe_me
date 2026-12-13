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

/// A person chip was tapped.
final class RecordValueStepDebtorSelected extends RecordValueStepEvent {
  final Debtor debtor;

  const RecordValueStepDebtorSelected({required this.debtor});

  @override
  List<Object?> get props => [debtor];
}

/// The "Nova pessoa" dialog was confirmed with [nickname].
final class RecordValueStepAddDebtorRequested extends RecordValueStepEvent {
  final String nickname;

  const RecordValueStepAddDebtorRequested({required this.nickname});

  @override
  List<Object?> get props => [nickname];
}

/// "Continuar", or the keyboard's ✓.
final class RecordValueStepContinueRequested extends RecordValueStepEvent {
  const RecordValueStepContinueRequested();
}
