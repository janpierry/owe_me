import 'dart:async';
import 'dart:math' as math;

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/edit_recurring_owe_record.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/end_recurring_owe_record.dart';
import 'package:owe_me/src/domain/validation/failures/recurrence_validation_failures.dart';
import 'package:owe_me/src/domain/validation/rules/description_rules.dart';
import 'package:owe_me/src/domain/validation/rules/record_amount_rules.dart';
import 'package:owe_me/src/domain/validation/rules/recurrence_rules.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/models/validatable_field_state/validatable_field_state.dart';
import 'package:owe_me/src/presentation/models/validatable_field_state/validatable_field_states.dart';

part 'edit_recurring_record_event.dart';
part 'edit_recurring_record_state.dart';

/// "Editar repetição" (`EditarRepeticao`, `docs/design/proposta.md` §3.7 C):
/// the amount, description, day of the month and how long an active
/// recurrence lasts, for the months not created yet; or "Encerrar".
///
/// Each field is checked as it is typed, by the same rules the domain uses
/// ([RecordAmountRules], [DescriptionRules], [RecurrenceRules]); a field's
/// message shows once it is typed in, or when the user saves.
class EditRecurringRecordBloc
    extends Bloc<EditRecurringRecordEvent, EditRecurringRecordState> {
  final EditRecurringOweRecord _editRecurringOweRecordUseCase;
  final EndRecurringOweRecord _endRecurringOweRecordUseCase;

  /// The clock for the day it ends on, replaced in tests.
  final DateTime Function() _now;

  EditRecurringRecordBloc({
    required RecurringOweRecord recurrence,
    required EditRecurringOweRecord editRecurringOweRecord,
    required EndRecurringOweRecord endRecurringOweRecord,
    this._now = DateTime.now,
  }) : _editRecurringOweRecordUseCase = editRecurringOweRecord,
       _endRecurringOweRecordUseCase = endRecurringOweRecord,
       super(EditRecurringRecordState.initial(recurrence, today: _now())) {
    on<EditRecurringRecordAmountChanged>(_changeAmount);
    on<EditRecurringRecordDescriptionChanged>(_changeDescription);
    on<EditRecurringRecordDayChanged>(_changeDay);
    on<EditRecurringRecordEndChanged>(_changeEnd);
    on<EditRecurringRecordMonthsChanged>(_changeMonths);
    // A double tap saves, or ends, once.
    on<EditRecurringRecordSaveRequested>(_save, transformer: droppable());
    on<EditRecurringRecordEndRequested>(_end, transformer: droppable());
  }

  void _changeAmount(
    EditRecurringRecordAmountChanged event,
    Emitter<EditRecurringRecordState> emit,
  ) {
    final failure = RecordAmountRules.validate(event.amount);
    emit(
      state.copyWith(
        amount: state.amount.copyWith(
          value: event.amount,
          failure: failure,
          removeFailure: failure == null,
          showError: true,
        ),
      ),
    );
  }

  void _changeDescription(
    EditRecurringRecordDescriptionChanged event,
    Emitter<EditRecurringRecordState> emit,
  ) {
    final failure = DescriptionRules.validate(event.description.trim());
    emit(
      state.copyWith(
        description: state.description.copyWith(
          value: event.description,
          failure: failure,
          removeFailure: failure == null,
          showError: true,
        ),
      ),
    );
  }

  void _changeDay(
    EditRecurringRecordDayChanged event,
    Emitter<EditRecurringRecordState> emit,
  ) {
    final day = int.tryParse(event.text.trim());
    emit(
      state.copyWith(
        day: EditRecurringRecordState.validatedDay(day, showError: true),
      ),
    );
  }

  void _changeEnd(
    EditRecurringRecordEndChanged event,
    Emitter<EditRecurringRecordState> emit,
  ) {
    emit(state.copyWith(hasEnd: event.hasEnd));
  }

  void _changeMonths(
    EditRecurringRecordMonthsChanged event,
    Emitter<EditRecurringRecordState> emit,
  ) {
    emit(state.copyWith(months: math.max(event.months, state.minMonths)));
  }

  FutureOr<void> _save(
    EditRecurringRecordSaveRequested event,
    Emitter<EditRecurringRecordState> emit,
  ) async {
    if (state.isBusy) return;
    final amount = RecordAmount.create(state.amount.value)
        .fold((failure) => null, (amount) => amount);
    final day = state.day.value;
    if (!state.isValid || amount == null || day == null) {
      emit(state.withErrorsShown());
      return;
    }

    emit(state.copyWith(status: EditRecurringRecordStatus.saving));
    final response = await _editRecurringOweRecordUseCase(
      recurrence: state.recurrence,
      amount: amount,
      description: state.trimmedDescription,
      dayOfMonth: day,
      occurrences: state.occurrences,
    );
    response.fold(
      (failure) =>
          emit(state.copyWith(status: EditRecurringRecordStatus.saveFailed)),
      (edited) => emit(
        state.copyWith(status: EditRecurringRecordStatus.saved, result: edited),
      ),
    );
  }

  FutureOr<void> _end(
    EditRecurringRecordEndRequested event,
    Emitter<EditRecurringRecordState> emit,
  ) async {
    if (state.isBusy) return;
    emit(state.copyWith(status: EditRecurringRecordStatus.ending));
    final response = await _endRecurringOweRecordUseCase(
      recurrence: state.recurrence,
      today: _now(),
    );
    response.fold(
      (failure) =>
          emit(state.copyWith(status: EditRecurringRecordStatus.endFailed)),
      (ended) => emit(
        state.copyWith(status: EditRecurringRecordStatus.ended, result: ended),
      ),
    );
  }
}
