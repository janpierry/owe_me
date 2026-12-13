import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

part 'debtor_event.dart';
part 'debtor_state.dart';

class DebtorBloc extends Bloc<DebtorEvent, DebtorState> {
  final LoadDebtors _loadDebtorsUseCase;
  final LoadDebtorMonetaryRecordHistory _loadDebtorMonetaryRecordHistoryUseCase;
  final LoadDebtorRecurringOweRecords _loadDebtorRecurringOweRecordsUseCase;
  final RemoveMonetaryRecordAndUpdateDebtor
  _removeMonetaryRecordAndUpdateDebtorUseCase;
  late Debtor _debtor;
  bool _hasDebtor = false;

  /// The loaded records, kept so that expanding a month redraws the history
  /// even when the last state was about something else (a failed removal).
  List<MonetaryRecord>? _history;
  Set<YearMonth> _expandedMonths = const {};

  /// The person's recurrences, active and ended, loaded with the history.
  /// Empty if they couldn't be loaded: the history still shows.
  List<RecurringOweRecord> _recurrences = const [];

  DebtorBloc({
    required LoadDebtors loadDebtors,
    required LoadDebtorMonetaryRecordHistory loadDebtorMonetaryRecordHistory,
    required LoadDebtorRecurringOweRecords loadDebtorRecurringOweRecords,
    required RemoveMonetaryRecordAndUpdateDebtor
    removeMonetaryRecordAndUpdateDebtor,
  }) : _loadDebtorsUseCase = loadDebtors,
       _loadDebtorMonetaryRecordHistoryUseCase =
           loadDebtorMonetaryRecordHistory,
       _loadDebtorRecurringOweRecordsUseCase = loadDebtorRecurringOweRecords,
       _removeMonetaryRecordAndUpdateDebtorUseCase =
           removeMonetaryRecordAndUpdateDebtor,
       super(DebtorMonetaryRecordHistoryInitial()) {
    on<DebtorPageInitialized>(_loadInitialData);
    on<DebtorMonetaryRecordHistoryLoadRequested>(
      _loadDebtorMonetaryRecordHistory,
    );
    // A newer refresh replaces one in flight, so an older read never lands
    // last.
    on<DebtorRefreshRequested>(_refresh, transformer: restartable());
    on<DebtorHistoryMonthToggled>(_toggleHistoryMonth);
    on<DebtorRemoveMonetaryRecordRequested>(_removeDebtorMonetaryRecord);
  }

  FutureOr<void> _loadInitialData(
    DebtorPageInitialized event,
    Emitter<DebtorState> emit,
  ) {
    emit(const DebtorPageLoading());
    _debtor = event.debtor;
    _hasDebtor = true;
    emit(DebtorPageLoaded(debtor: _debtor));
    add(DebtorMonetaryRecordHistoryLoadRequested());
  }

  FutureOr<void> _loadDebtorMonetaryRecordHistory(
    DebtorMonetaryRecordHistoryLoadRequested event,
    Emitter<DebtorState> emit,
  ) async {
    emit(DebtorMonetaryRecordHistoryLoading());
    await _loadHistory(emit);
  }

  /// Recurring records were created in the background: reads the person
  /// again, for the balance they now have, and their history, keeping what
  /// is on screen until the new data arrives. If the person can't be read,
  /// the history still reloads.
  FutureOr<void> _refresh(
    DebtorRefreshRequested event,
    Emitter<DebtorState> emit,
  ) async {
    if (!_hasDebtor) return;
    final response = await _loadDebtorsUseCase();
    final stored = response.fold(
      (failure) => null,
      (people) => people.where((person) => person.id == _debtor.id).firstOrNull,
    );
    if (stored != null && stored != _debtor) {
      _debtor = stored;
      emit(DebtorPageLoaded(debtor: stored));
    }
    await _loadHistory(emit);
  }

  /// Loads the records and the recurrences together: a record made by a
  /// recurrence says how it repeats ("2 de 10"), and the "Repetições" entry
  /// shows when there is any.
  Future<void> _loadHistory(Emitter<DebtorState> emit) async {
    final (response, recurrences) = await (
      _loadDebtorMonetaryRecordHistoryUseCase(_debtor),
      _loadDebtorRecurringOweRecordsUseCase(_debtor),
    ).wait;
    _recurrences = recurrences.fold((failure) => const [], (loaded) => loaded);
    response.fold(
      (exception) =>
          emit(DebtorMonetaryRecordHistoryError(message: exception.message)),
      (monetaryRecordHistory) {
        _history = monetaryRecordHistory;
        if (monetaryRecordHistory.isEmpty) {
          emit(DebtorMonetaryRecordHistoryEmpty(recurrences: _recurrences));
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
        recurrences: _recurrences,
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
