import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/failures/debtor_failures.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/validation/rules/nickname_rules.dart';
import 'package:owe_me/src/domain/validation/rules/record_amount_rules.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/models/validatable_field_state/validatable_field_states.dart';

part 'record_value_step_event.dart';
part 'record_value_step_state.dart';

/// The record flow's first step, "Valor": the type, the amount and the person
/// (`docs/design/proposta.md` §3.3, artboards `AnotarValor`, `AnotarErro`,
/// `AnotarValorPagou` and `AnotarPagouSemPessoa`).
///
/// It collects and validates them, and fills in the whole balance when a
/// payment's "Tudo" chip is tapped. Where "Continuar" leads is up to the
/// page's caller (`RecordFlow`), because it depends on how the step was opened.
///
/// With no people at all (`PrimeiraAnotacao`), the person is a name typed in
/// a field instead of a chip, and "Continuar" saves them before handing them
/// on: the later steps always get a saved person.
class RecordValueStepBloc
    extends Bloc<RecordValueStepEvent, RecordValueStepState> {
  final LoadDebtors _loadDebtorsUseCase;
  final AddDebtor _addDebtorUseCase;

  RecordValueStepBloc({
    required RecordValueStepSetup setup,
    required LoadDebtors loadDebtors,
    required AddDebtor addDebtor,
  }) : _loadDebtorsUseCase = loadDebtors,
       _addDebtorUseCase = addDebtor,
       super(RecordValueStepState.initial(setup)) {
    on<RecordValueStepLoadDebtorsRequested>(_loadDebtors);
    on<RecordValueStepKindChanged>(_changeKind);
    on<RecordValueStepAmountChanged>(_changeAmount);
    on<RecordValueStepWholeBalanceSelected>(_selectWholeBalance);
    on<RecordValueStepDebtorSelected>(_selectDebtor);
    on<RecordValueStepPersonAdded>(_addPerson);
    on<RecordValueStepNewPersonNameChanged>(_changeNewPersonName);
    // A second tap while the new person is being saved is dropped, so they
    // are saved once.
    on<RecordValueStepContinueRequested>(_continue, transformer: droppable());
  }

  FutureOr<void> _loadDebtors(
    RecordValueStepLoadDebtorsRequested event,
    Emitter<RecordValueStepState> emit,
  ) async {
    if (!state.canChangePerson) return;

    final response = await _loadDebtorsUseCase();
    response.fold(
      (failure) => emit(state.copyWith(debtorsStatus: FormStatus.error)),
      (debtors) {
        final selected = _preselect(debtors, state.selectedDebtor);
        emit(
          _followWholeBalance(
            state.copyWith(
              debtors: debtors,
              debtorsStatus: FormStatus.success,
              selectedDebtor: selected,
              removeSelectedDebtor: selected == null,
              isFirstRecord: debtors.isEmpty,
            ),
          ),
        );
      },
    );
  }

  /// The person to start with, taken from [debtors] so their balance is
  /// current: the one already selected (the step was opened with them, or the
  /// user picked them before a reload); otherwise the first person, the first
  /// chip, in the order of the Home list (#88).
  Debtor? _preselect(List<Debtor> debtors, Debtor? current) {
    if (current != null) return _findById(debtors, current);
    return debtors.firstOrNull;
  }

  Debtor? _findById(List<Debtor> debtors, Debtor debtor) {
    return debtors.where((loaded) => loaded.id == debtor.id).firstOrNull;
  }

  void _changeKind(
    RecordValueStepKindChanged event,
    Emitter<RecordValueStepState> emit,
  ) {
    final changesFamily = event.kind.isPayment != state.kind.isPayment;
    if (changesFamily && !state.mode.canChangeFamily) return;

    // The amount stays as typed; only a payment has "Tudo".
    emit(
      state.copyWith(
        kind: event.kind,
        isWholeBalance: state.isWholeBalance && event.kind.isPayment,
      ),
    );
  }

  void _changeAmount(
    RecordValueStepAmountChanged event,
    Emitter<RecordValueStepState> emit,
  ) {
    final isTheSame = event.amount == state.amount.value;
    emit(
      _withAmount(
        state,
        event.amount,
        isWholeBalance: state.isWholeBalance && isTheSame,
      ),
    );
  }

  void _selectWholeBalance(
    RecordValueStepWholeBalanceSelected event,
    Emitter<RecordValueStepState> emit,
  ) {
    final wholeBalance = state.wholeBalance;
    if (wholeBalance == null) return;

    emit(_withAmount(state, wholeBalance, isWholeBalance: true));
  }

  void _selectDebtor(
    RecordValueStepDebtorSelected event,
    Emitter<RecordValueStepState> emit,
  ) {
    if (!state.canChangePerson) return;

    emit(_followWholeBalance(state.copyWith(selectedDebtor: event.debtor)));
  }

  /// [from] with [amount], validated. The error shows only once "Continuar"
  /// was tapped.
  RecordValueStepState _withAmount(
    RecordValueStepState from,
    Money amount, {
    required bool isWholeBalance,
  }) {
    final failure = RecordAmountRules.validate(amount);
    return from.copyWith(
      isWholeBalance: isWholeBalance,
      amount: from.amount.copyWith(
        value: amount,
        failure: failure,
        removeFailure: failure == null,
        showError: from.continueAttempted && failure != null,
      ),
    );
  }

  /// With "Tudo" on, the amount follows the chosen person's balance; when
  /// they owe nothing, it goes back to empty and "Tudo" off. An amount typed
  /// by hand stays (`docs/design/proposta.md` §3.3, "Outros casos").
  RecordValueStepState _followWholeBalance(RecordValueStepState from) {
    if (!from.isWholeBalance) return from;

    final wholeBalance = from.wholeBalance;
    return _withAmount(
      from,
      wholeBalance ?? Money.zero,
      isWholeBalance: wholeBalance != null,
    );
  }

  /// The "Nova pessoa" sheet already saved the person (#64), or picked the
  /// one who has the typed nickname: list them and select them.
  FutureOr<void> _addPerson(
    RecordValueStepPersonAdded event,
    Emitter<RecordValueStepState> emit,
  ) async {
    if (!state.canChangePerson) return;
    final saved = event.debtor;

    // Reload rather than append, so the chips keep the order the list has
    // everywhere else.
    final response = await _loadDebtorsUseCase();
    final debtors = response.fold(
      (failure) => [...state.debtors, saved],
      (debtors) => debtors,
    );
    emit(
      _followWholeBalance(
        state.copyWith(
          debtors: debtors,
          debtorsStatus: FormStatus.success,
          selectedDebtor: _findById(debtors, saved) ?? saved,
        ),
      ),
    );
  }

  void _changeNewPersonName(
    RecordValueStepNewPersonNameChanged event,
    Emitter<RecordValueStepState> emit,
  ) {
    final failure = NicknameRules.validate(event.name);
    emit(
      state.copyWith(
        newPersonName: state.newPersonName.copyWith(
          value: event.name,
          failure: failure,
          removeFailure: failure == null,
          showError: state.continueAttempted && failure != null,
        ),
        newPersonSaveFailed: false,
      ),
    );
  }

  Future<void> _continue(
    RecordValueStepContinueRequested event,
    Emitter<RecordValueStepState> emit,
  ) async {
    final amountFailure = RecordAmountRules.validate(state.amount.value);
    final checked = state.copyWith(
      continueAttempted: true,
      amount: state.amount.copyWith(
        failure: amountFailure,
        removeFailure: amountFailure == null,
        showError: amountFailure != null,
      ),
      newPersonName: state.newPersonName.copyWith(
        showError: !state.newPersonName.isValid,
      ),
    );
    if (!checked.isValid || !checked.isFirstRecord) {
      _finish(
        emit,
        checked,
        checked.isValid ? FormStatus.success : FormStatus.error,
      );
      return;
    }

    emit(checked.copyWith(status: FormStatus.loading));
    final person = await _personNamed(checked.newPersonName.value.trim());
    _finish(
      emit,
      person == null
          ? state.copyWith(newPersonSaveFailed: true)
          : state.copyWith(selectedDebtor: person),
      person == null ? FormStatus.error : FormStatus.success,
    );
  }

  /// Reports [status] for [checked], then goes back to
  /// [FormStatus.initial], ready for the next "Continuar".
  void _finish(
    Emitter<RecordValueStepState> emit,
    RecordValueStepState checked,
    FormStatus status,
  ) {
    emit(checked.copyWith(status: status));
    emit(state.copyWith(status: FormStatus.initial));
  }

  /// The person named [name] for the first record, or null if they couldn't
  /// be saved.
  ///
  /// Back from the next step, the person this step already saved is reused.
  /// A name that is already taken goes on with whoever has it: nicknames are
  /// unique (#44), so it is the same person.
  Future<Debtor?> _personNamed(String name) async {
    final alreadySaved = state.selectedDebtor;
    if (alreadySaved != null && alreadySaved.hasNickname(name)) {
      return alreadySaved;
    }

    final person = Debtor.create(nickname: name);
    if (person.isLeft()) return null;
    final result = await _addDebtorUseCase(debtor: person.asRight());
    if (result.isRight()) return result.asRight();
    if (result.asLeft() is! DebtorNicknameAlreadyExistsFailure) return null;

    final people = await _loadDebtorsUseCase();
    return people.fold(
      (_) => null,
      (people) => people.where((saved) => saved.hasNickname(name)).firstOrNull,
    );
  }
}
