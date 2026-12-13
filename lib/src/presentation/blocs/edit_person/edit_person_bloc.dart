import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/failures/debtor_failures.dart';
import 'package:owe_me/src/domain/use_cases/debtor/edit_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/debtor/remove_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/validation/rules/nickname_rules.dart';
import 'package:owe_me/src/presentation/models/validatable_field_state/validatable_field_states.dart';

part 'edit_person_event.dart';
part 'edit_person_state.dart';

/// Drives the "Editar pessoa" sheet (`EditarPessoa`, `ExcluirPessoa`): renames
/// the person with the same validation and duplicate check as "Nova pessoa",
/// counts their records and recurrences for the delete warning, and deletes
/// them.
class EditPersonBloc extends Bloc<EditPersonEvent, EditPersonState> {
  final EditDebtor _editDebtorUseCase;
  final RemoveDebtor _removeDebtorUseCase;
  final LoadDebtors _loadDebtorsUseCase;
  final LoadDebtorMonetaryRecordHistory _loadHistoryUseCase;
  final LoadDebtorRecurringOweRecords _loadRecurrencesUseCase;
  late Debtor _person;

  EditPersonBloc({
    required EditDebtor editDebtor,
    required RemoveDebtor removeDebtor,
    required LoadDebtors loadDebtors,
    required LoadDebtorMonetaryRecordHistory loadDebtorMonetaryRecordHistory,
    required LoadDebtorRecurringOweRecords loadDebtorRecurringOweRecords,
  }) : _editDebtorUseCase = editDebtor,
       _removeDebtorUseCase = removeDebtor,
       _loadDebtorsUseCase = loadDebtors,
       _loadHistoryUseCase = loadDebtorMonetaryRecordHistory,
       _loadRecurrencesUseCase = loadDebtorRecurringOweRecords,
       super(const EditPersonState.initial()) {
    on<EditPersonStarted>(_onStarted);
    on<EditPersonNicknameChanged>(_onNicknameChanged);
    // A second ✓ while saving, or a second delete, is dropped.
    on<EditPersonSubmitted>(_onSubmitted, transformer: droppable());
    on<EditPersonDeleteConfirmed>(_onDeleteConfirmed, transformer: droppable());
  }

  FutureOr<void> _onStarted(
    EditPersonStarted event,
    Emitter<EditPersonState> emit,
  ) async {
    _person = event.person;
    emit(
      state.copyWith(
        nickname: ValidatableNicknameState(value: _person.nickname),
      ),
    );

    // Without a count the warning names that kind in general, so a failure
    // here doesn't block anything.
    final history = await _loadHistoryUseCase(_person);
    if (history.isRight()) {
      emit(state.copyWith(recordCount: history.asRight().length));
    }
    final recurrences = await _loadRecurrencesUseCase(_person);
    if (recurrences.isRight()) {
      emit(state.copyWith(recurrenceCount: recurrences.asRight().length));
    }
  }

  FutureOr<void> _onNicknameChanged(
    EditPersonNicknameChanged event,
    Emitter<EditPersonState> emit,
  ) {
    emit(
      state.copyWith(
        nickname: ValidatableNicknameState(
          value: event.nickname,
          failure: NicknameRules.validate(event.nickname),
          showError: true,
        ),
        status: EditPersonStatus.editing,
        removeNicknameTakenBy: true,
      ),
    );
  }

  FutureOr<void> _onSubmitted(
    EditPersonSubmitted event,
    Emitter<EditPersonState> emit,
  ) async {
    final failure = NicknameRules.validate(state.nickname.value);
    if (failure != null) {
      emit(
        state.copyWith(
          nickname: state.nickname.copyWith(failure: failure, showError: true),
          status: EditPersonStatus.editing,
        ),
      );
      return;
    }

    final nickname = state.nickname.value.trim();
    if (nickname == _person.nickname) {
      emit(state.copyWith(status: EditPersonStatus.unchanged));
      return;
    }

    final renamed = _person.copyWith(nickname: nickname);
    if (renamed.isLeft()) {
      emit(state.copyWith(status: EditPersonStatus.saveFailed));
      return;
    }

    emit(
      state.copyWith(
        status: EditPersonStatus.saving,
        removeNicknameTakenBy: true,
      ),
    );
    final result = await _editDebtorUseCase(debtor: renamed.asRight());

    if (result.isRight()) {
      emit(
        state.copyWith(
          status: EditPersonStatus.saved,
          savedPerson: renamed.asRight(),
        ),
      );
      return;
    }

    final takenBy = result.asLeft() is DebtorNicknameAlreadyExistsFailure
        ? await _findOtherPersonWithNickname(nickname)
        : null;
    emit(
      takenBy == null
          ? state.copyWith(status: EditPersonStatus.saveFailed)
          : state.copyWith(
              status: EditPersonStatus.editing,
              nicknameTakenBy: takenBy,
            ),
    );
  }

  FutureOr<void> _onDeleteConfirmed(
    EditPersonDeleteConfirmed event,
    Emitter<EditPersonState> emit,
  ) async {
    emit(state.copyWith(status: EditPersonStatus.deleting));
    final result = await _removeDebtorUseCase(debtor: _person);
    emit(
      state.copyWith(
        status: result.isRight()
            ? EditPersonStatus.deleted
            : EditPersonStatus.deleteFailed,
      ),
    );
  }

  /// The saved person, other than the one being edited, whose nickname
  /// matches [nickname], or null if they can't be loaded.
  Future<Debtor?> _findOtherPersonWithNickname(String nickname) async {
    final people = await _loadDebtorsUseCase();
    return people.fold(
      (_) => null,
      (people) => people
          .where(
            (person) => person.id != _person.id && person.hasNickname(nickname),
          )
          .firstOrNull,
    );
  }
}
