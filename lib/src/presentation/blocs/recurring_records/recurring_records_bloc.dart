import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';

part 'recurring_records_event.dart';
part 'recurring_records_state.dart';

/// A person's "Repetições" (`PessoaRepeticoes`, `docs/design/proposta.md`
/// §3.7 C): their recurrences, the active ones apart from the ended ones.
///
/// Editing and ending one happens on its own page; this one loads again
/// when the user comes back, or when records were created in the
/// background.
class RecurringRecordsBloc
    extends Bloc<RecurringRecordsEvent, RecurringRecordsState> {
  final Debtor _debtor;
  final LoadDebtorRecurringOweRecords _loadDebtorRecurringOweRecordsUseCase;

  /// The clock for "today" in the dates shown, replaced in tests.
  final DateTime Function() _now;

  RecurringRecordsBloc({
    required Debtor debtor,
    required LoadDebtorRecurringOweRecords loadDebtorRecurringOweRecords,
    DateTime Function() now = DateTime.now,
  }) : _debtor = debtor,
       _loadDebtorRecurringOweRecordsUseCase = loadDebtorRecurringOweRecords,
       _now = now,
       super(RecurringRecordsState(debtor: debtor, today: now())) {
    // A newer load replaces one in flight, so an older list never lands
    // last.
    on<RecurringRecordsLoadRequested>(_load, transformer: restartable());
  }

  FutureOr<void> _load(
    RecurringRecordsLoadRequested event,
    Emitter<RecurringRecordsState> emit,
  ) async {
    // A reload keeps the list on screen until the new one arrives.
    if (state.status != FormStatus.success) {
      emit(state.copyWith(status: FormStatus.loading));
    }
    final response = await _loadDebtorRecurringOweRecordsUseCase(_debtor);
    response.fold(
      (failure) => emit(state.copyWith(status: FormStatus.error)),
      (recurrences) => emit(
        state.copyWith(
          status: FormStatus.success,
          recurrences: recurrences,
          today: _now(),
        ),
      ),
    );
  }
}
