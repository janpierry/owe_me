part of 'record_value_step_bloc.dart';

final class RecordValueStepState extends Equatable {
  final RecordValueStepMode mode;
  final RecordKind kind;
  final ValidatableAmountState amount;

  /// The people offered as chips, in the order they were loaded.
  final List<Debtor> debtors;

  /// Loading [debtors]: [FormStatus.loading], then [FormStatus.success] or
  /// [FormStatus.error].
  final FormStatus debtorsStatus;

  final Debtor? selectedDebtor;

  /// Whether "Continuar" was tapped at least once. Errors show only after
  /// that (`AnotarErro`).
  final bool continueAttempted;

  /// The outcome of the last "Continuar": [FormStatus.success] or
  /// [FormStatus.error], then back to [FormStatus.initial].
  final FormStatus status;

  /// The outcome of the last "Nova pessoa": [FormStatus.error] when it could
  /// not be saved, then back to [FormStatus.initial].
  final FormStatus addDebtorStatus;

  const RecordValueStepState({
    required this.mode,
    required this.kind,
    required this.amount,
    required this.debtors,
    required this.debtorsStatus,
    this.selectedDebtor,
    this.continueAttempted = false,
    this.status = FormStatus.initial,
    this.addDebtorStatus = FormStatus.initial,
  });

  factory RecordValueStepState.initial(RecordValueStepSetup setup) {
    final amount = setup.amount ?? Money.zero;
    final canChangePerson = setup.mode.canChangePerson;
    return RecordValueStepState(
      mode: setup.mode,
      kind: setup.kind,
      amount: ValidatableAmountState(
        value: amount,
        failure: RecordAmountRules.validate(amount),
      ),
      // A fixed person needs no list: it is the only chip.
      debtors: canChangePerson ? const [] : [setup.debtor!],
      debtorsStatus: canChangePerson ? FormStatus.loading : FormStatus.success,
      selectedDebtor: setup.debtor,
    );
  }

  bool get canChangePerson => mode.canChangePerson;

  bool get showDebtorError => continueAttempted && selectedDebtor == null;

  bool get isValid => amount.isValid && selectedDebtor != null;

  /// What "Continuar" hands on. Only valid when [isValid].
  RecordValueStepResult get result => RecordValueStepResult(
    kind: kind,
    debtor: selectedDebtor!,
    amount: amount.value,
  );

  /// Whether [debtor] is the selected one. Compares ids, so a copy loaded
  /// with a newer balance still counts.
  bool isSelected(Debtor debtor) => selectedDebtor?.id == debtor.id;

  RecordValueStepState copyWith({
    RecordKind? kind,
    ValidatableAmountState? amount,
    List<Debtor>? debtors,
    FormStatus? debtorsStatus,
    Debtor? selectedDebtor,
    bool removeSelectedDebtor = false,
    bool? continueAttempted,
    FormStatus? status,
    FormStatus? addDebtorStatus,
  }) {
    return RecordValueStepState(
      mode: mode,
      kind: kind ?? this.kind,
      amount: amount ?? this.amount,
      debtors: debtors ?? this.debtors,
      debtorsStatus: debtorsStatus ?? this.debtorsStatus,
      selectedDebtor: removeSelectedDebtor
          ? null
          : (selectedDebtor ?? this.selectedDebtor),
      continueAttempted: continueAttempted ?? this.continueAttempted,
      status: status ?? this.status,
      addDebtorStatus: addDebtorStatus ?? this.addDebtorStatus,
    );
  }

  @override
  List<Object?> get props => [
    mode,
    kind,
    amount,
    debtors,
    debtorsStatus,
    selectedDebtor,
    continueAttempted,
    status,
    addDebtorStatus,
  ];
}
