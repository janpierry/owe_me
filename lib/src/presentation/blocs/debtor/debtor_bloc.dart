import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';

part 'debtor_event.dart';
part 'debtor_state.dart';

class DebtorBloc extends Bloc<DebtorEvent, DebtorState> {
  final LoadDebtorMonetaryRecordHistory _loadDebtorMonetaryRecordHistoryUseCase;
  final RemoveMonetaryRecordAndUpdateDebtor
  _removeMonetaryRecordAndUpdateDebtorUseCase;
  late Debtor _debtor;

  DebtorBloc({
    required LoadDebtorMonetaryRecordHistory loadDebtorMonetaryRecordHistory,
    required RemoveMonetaryRecordAndUpdateDebtor
    removeMonetaryRecordAndUpdateDebtor,
  }) : _loadDebtorMonetaryRecordHistoryUseCase =
           loadDebtorMonetaryRecordHistory,
       _removeMonetaryRecordAndUpdateDebtorUseCase =
           removeMonetaryRecordAndUpdateDebtor,
       super(DebtorMonetaryRecordHistoryInitial()) {
    on<DebtorPageInitialized>(_loadInitialData);
    on<DebtorMonetaryRecordHistoryLoadRequested>(
      _loadDebtorMonetaryRecordHistory,
    );
    on<DebtorRemoveMonetaryRecordRequested>(_removeDebtorMonetaryRecord);
  }

  FutureOr<void> _loadInitialData(
    DebtorPageInitialized event,
    Emitter<DebtorState> emit,
  ) {
    emit(const DebtorPageLoading());
    _debtor = event.debtor;
    emit(DebtorPageLoaded(debtor: _debtor));
    add(DebtorMonetaryRecordHistoryLoadRequested());
  }

  FutureOr<void> _loadDebtorMonetaryRecordHistory(
    DebtorMonetaryRecordHistoryLoadRequested event,
    Emitter<DebtorState> emit,
  ) async {
    emit(DebtorMonetaryRecordHistoryLoading());
    final response = await _loadDebtorMonetaryRecordHistoryUseCase(_debtor);
    response.fold(
      (exception) =>
          emit(DebtorMonetaryRecordHistoryError(message: exception.message)),
      (monetaryRecordHistory) {
        if (monetaryRecordHistory.isEmpty) {
          emit(DebtorMonetaryRecordHistoryEmpty());
          return;
        }
        emit(
          DebtorMonetaryRecordHistoryLoaded(
            monetaryRecordHistory: monetaryRecordHistory,
            debtor: _debtor,
          ),
        );
      },
    );
  }

  FutureOr<void> _removeDebtorMonetaryRecord(
    DebtorRemoveMonetaryRecordRequested event,
    Emitter<DebtorState> emit,
  ) async {
    emit(DebtorRemoveMonetaryRecordInProgress());
    final response = await _removeMonetaryRecordAndUpdateDebtorUseCase(
      monetaryRecord: event.monetaryRecord,
      recordDebtor: _debtor,
    );
    response.fold(
      (exception) =>
          emit(DebtorRemoveMonetaryRecordError(message: exception.message)),
      (updatedDebtor) {
        emit(DebtorRemoveMonetaryRecordSuccess(updatedDebtor: updatedDebtor));
      },
    );
  }
}
