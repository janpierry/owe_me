import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/failures/debtor_failures.dart';
import 'package:owe_me/src/domain/use_cases/debtor/add_debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/validation/rules/nickname_rules.dart';
import 'package:owe_me/src/presentation/models/validatable_field_state/validatable_field_states.dart';

part 'new_person_event.dart';
part 'new_person_state.dart';

/// Drives the "Nova pessoa" sheet (`NovaPessoa`, `NovaPessoaErro`): validates
/// the nickname as it is typed, saves the person, and on a duplicate finds
/// who already has the nickname so the sheet can offer to open them (#44).
class NewPersonBloc extends Bloc<NewPersonEvent, NewPersonState> {
  final AddDebtor _addDebtorUseCase;
  final LoadDebtors _loadDebtorsUseCase;

  NewPersonBloc({
    required AddDebtor addDebtor,
    required LoadDebtors loadDebtors,
  }) : _addDebtorUseCase = addDebtor,
       _loadDebtorsUseCase = loadDebtors,
       super(NewPersonState.initial()) {
    on<NewPersonNicknameChanged>(_onNicknameChanged);
    // A second ✓ while saving is dropped, so the person is saved once.
    on<NewPersonSubmitted>(_onSubmitted, transformer: droppable());
    on<NewPersonDuplicateDismissed>(_onDuplicateDismissed);
  }

  FutureOr<void> _onNicknameChanged(
    NewPersonNicknameChanged event,
    Emitter<NewPersonState> emit,
  ) {
    // Typing shows the rule errors live, and leaves the duplicate or save
    // error behind: they were about the previous nickname.
    emit(
      state.copyWith(
        nickname: ValidatableNicknameState(
          value: event.nickname,
          failure: NicknameRules.validate(event.nickname),
          showError: true,
        ),
        status: NewPersonStatus.editing,
        removeNicknameTakenBy: true,
      ),
    );
  }

  FutureOr<void> _onSubmitted(
    NewPersonSubmitted event,
    Emitter<NewPersonState> emit,
  ) async {
    final failure = NicknameRules.validate(state.nickname.value);
    if (failure != null) {
      emit(
        state.copyWith(
          nickname: state.nickname.copyWith(failure: failure, showError: true),
          status: NewPersonStatus.editing,
        ),
      );
      return;
    }

    final nickname = state.nickname.value.trim();
    final person = Debtor.create(nickname: nickname);
    if (person.isLeft()) {
      emit(state.copyWith(status: NewPersonStatus.saveFailed));
      return;
    }

    emit(
      state.copyWith(
        status: NewPersonStatus.saving,
        removeNicknameTakenBy: true,
      ),
    );
    final result = await _addDebtorUseCase(debtor: person.asRight());

    if (result.isRight()) {
      emit(
        state.copyWith(
          status: NewPersonStatus.saved,
          savedPerson: result.asRight(),
        ),
      );
      return;
    }

    final takenBy = result.asLeft() is DebtorNicknameAlreadyExistsFailure
        ? await _findPersonWithNickname(nickname)
        : null;
    emit(
      takenBy == null
          ? state.copyWith(status: NewPersonStatus.saveFailed)
          : state.copyWith(
              status: NewPersonStatus.editing,
              nicknameTakenBy: takenBy,
            ),
    );
  }

  FutureOr<void> _onDuplicateDismissed(
    NewPersonDuplicateDismissed event,
    Emitter<NewPersonState> emit,
  ) {
    emit(state.copyWith(removeNicknameTakenBy: true));
  }

  /// The saved person whose nickname matches [nickname], or null if they
  /// can't be loaded.
  Future<Debtor?> _findPersonWithNickname(String nickname) async {
    final people = await _loadDebtorsUseCase();
    return people.fold(
      (_) => null,
      (people) =>
          people.where((person) => person.hasNickname(nickname)).firstOrNull,
    );
  }
}
