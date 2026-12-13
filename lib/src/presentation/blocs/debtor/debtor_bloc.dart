import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

part 'debtor_event.dart';
part 'debtor_state.dart';

class DebtorBloc extends Bloc<DebtorEvent, DebtorState> {
  final LoadDebtorMonetaryRecordHistory _loadDebtorMonetaryRecordHistoryUseCase;
  final RemoveMonetaryRecordAndUpdateDebtor
  _removeMonetaryRecordAndUpdateDebtorUseCase;
  late Debtor _debtor;

  /// The loaded records, kept so that expanding a month redraws the history
  /// even when the last state was about something else (a failed removal).
  List<MonetaryRecord>? _history;
  Set<YearMonth> _expandedMonths = const {};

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
    on<DebtorHistoryMonthToggled>(_toggleHistoryMonth);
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
        _history = monetaryRecordHistory;
        if (monetaryRecordHistory.isEmpty) {
          emit(DebtorMonetaryRecordHistoryEmpty());
          return;
        }
        _emitHistory(emit);
      },
    );
  }

  void _toggleHistoryMonth(
    DebtorHistoryMonthToggled event,
    Emitter<DebtorState> emit,
  ) {
    final history = _history;
    if (history == null || history.isEmpty) return;
    final month = event.month;
    _expandedMonths = _expandedMonths.contains(month)
        ? ({..._expandedMonths}..remove(month))
        : {..._expandedMonths, month};
    _emitHistory(emit);
  }

  void _emitHistory(Emitter<DebtorState> emit) {
    emit(
      DebtorMonetaryRecordHistoryLoaded(
        monetaryRecordHistory: _history!,
        debtor: _debtor,
        expandedMonths: _expandedMonths,
      ),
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
