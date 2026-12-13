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

  /// Whether there was nobody to choose when the people loaded
  /// (`PrimeiraAnotacao`). The chips give way to a field for the new person's
  /// [newPersonName], and "Continuar" saves them.
  final bool isFirstRecord;

  /// The name typed for the new person in the first record, validated with
  /// `NicknameRules`.
  final ValidatableNicknameState newPersonName;

  /// Whether saving the new person failed for a reason other than the name.
  final bool newPersonSaveFailed;

  /// Whether "Continuar" was tapped at least once. Errors show only after
  /// that (`AnotarErro`).
  final bool continueAttempted;

  /// The outcome of the last "Continuar": [FormStatus.success] or
  /// [FormStatus.error], then back to [FormStatus.initial].
  final FormStatus status;

  const RecordValueStepState({
    required this.mode,
    required this.kind,
    required this.amount,
    required this.debtors,
    required this.debtorsStatus,
    this.selectedDebtor,
    this.isFirstRecord = false,
    required this.newPersonName,
    this.newPersonSaveFailed = false,
    this.continueAttempted = false,
    this.status = FormStatus.initial,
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
      newPersonName: ValidatableNicknameState(
        value: '',
        failure: NicknameRules.validate(''),
      ),
    );
  }

  bool get canChangePerson => mode.canChangePerson;

  bool get showDebtorError =>
      !isFirstRecord && continueAttempted && selectedDebtor == null;

  /// Whether every field is filled in. In the first record the person is the
  /// typed name, saved only once this holds.
  bool get isValid =>
      amount.isValid &&
      (isFirstRecord ? newPersonName.isValid : selectedDebtor != null);

  /// What "Continuar" hands on. Only valid when [isValid], and in the first
  /// record once the new person is saved.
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
    bool? isFirstRecord,
    ValidatableNicknameState? newPersonName,
    bool? newPersonSaveFailed,
    bool? continueAttempted,
    FormStatus? status,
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
      isFirstRecord: isFirstRecord ?? this.isFirstRecord,
      newPersonName: newPersonName ?? this.newPersonName,
      newPersonSaveFailed: newPersonSaveFailed ?? this.newPersonSaveFailed,
      continueAttempted: continueAttempted ?? this.continueAttempted,
      status: status ?? this.status,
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
    isFirstRecord,
    newPersonName,
    newPersonSaveFailed,
    continueAttempted,
    status,
  ];
}
