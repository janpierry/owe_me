import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/validation/rules/record_amount_rules.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';
import 'package:owe_me/src/presentation/models/validatable_field_state/validatable_field_states.dart';

part 'record_value_step_event.dart';
part 'record_value_step_state.dart';

/// The record flow's first step, "Valor": the type, the amount and the person
/// (`docs/design/proposta.md` §3.3, artboards `AnotarValor` and `AnotarErro`).
///
/// It only collects and validates them. Where "Continuar" leads is up to the
/// page's caller (`RecordFlow`), because it depends on how the step was opened.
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
    on<RecordValueStepDebtorSelected>(_selectDebtor);
    on<RecordValueStepAddDebtorRequested>(_addDebtor, transformer: droppable());
    on<RecordValueStepContinueRequested>(_continue);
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
          state.copyWith(
            debtors: debtors,
            debtorsStatus: FormStatus.success,
            selectedDebtor: selected,
            removeSelectedDebtor: selected == null,
          ),
        );
      },
    );
  }

  /// The person to start with: the one the step was opened with, taken from
  /// [debtors] so its balance is current; otherwise the only person, if
  /// there is just one (#46).
  Debtor? _preselect(List<Debtor> debtors, Debtor? current) {
    if (current != null) return _findById(debtors, current);
    return debtors.length == 1 ? debtors.single : null;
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

    emit(state.copyWith(kind: event.kind));
  }

  void _changeAmount(
    RecordValueStepAmountChanged event,
    Emitter<RecordValueStepState> emit,
  ) {
    final failure = RecordAmountRules.validate(event.amount);
    emit(
      state.copyWith(
        amount: state.amount.copyWith(
          value: event.amount,
          failure: failure,
          removeFailure: failure == null,
          showError: state.continueAttempted && failure != null,
        ),
      ),
    );
  }

  void _selectDebtor(
    RecordValueStepDebtorSelected event,
    Emitter<RecordValueStepState> emit,
  ) {
    if (!state.canChangePerson) return;

    emit(state.copyWith(selectedDebtor: event.debtor));
  }

  FutureOr<void> _addDebtor(
    RecordValueStepAddDebtorRequested event,
    Emitter<RecordValueStepState> emit,
  ) async {
    if (!state.canChangePerson) return;

    final saved = await _saveDebtor(event.nickname);
    if (saved == null) {
      emit(state.copyWith(addDebtorStatus: FormStatus.error));
      emit(state.copyWith(addDebtorStatus: FormStatus.initial));
      return;
    }

    // Reload rather than append, so the chips keep the order the list has
    // everywhere else.
    final response = await _loadDebtorsUseCase();
    final debtors = response.fold(
      (failure) => [...state.debtors, saved],
      (debtors) => debtors,
    );
    emit(
      state.copyWith(
        debtors: debtors,
        debtorsStatus: FormStatus.success,
        selectedDebtor: _findById(debtors, saved) ?? saved,
      ),
    );
  }

  /// The saved person, with its id; null if the nickname is invalid or the
  /// save failed. The dialog validates the nickname first, so in practice
  /// only the save can fail.
  Future<Debtor?> _saveDebtor(String nickname) async {
    final debtor = Debtor.create(nickname: nickname);
    if (debtor.isLeft()) return null;
    final response = await _addDebtorUseCase(debtor: debtor.asRight());
    return response.fold((failure) => null, (saved) => saved);
  }

  void _continue(
    RecordValueStepContinueRequested event,
    Emitter<RecordValueStepState> emit,
  ) {
    final amountFailure = RecordAmountRules.validate(state.amount.value);
    final checked = state.copyWith(
      continueAttempted: true,
      amount: state.amount.copyWith(
        failure: amountFailure,
        removeFailure: amountFailure == null,
        showError: amountFailure != null,
      ),
    );
    emit(
      checked.copyWith(
        status: checked.isValid ? FormStatus.success : FormStatus.error,
      ),
    );
    emit(state.copyWith(status: FormStatus.initial));
  }
}
