import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/add_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/edit_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_debtor_monetary_record_history.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/load_debtor_recurring_owe_records.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_flow_result.dart';

part 'debtor_event.dart';
part 'debtor_state.dart';

/// A person's page: their balance and history, and "Desfazer" for what the
/// record flow did from here (#61).
class DebtorBloc extends Bloc<DebtorEvent, DebtorState> {
  final LoadDebtors _loadDebtorsUseCase;
  final LoadDebtorMonetaryRecordHistory _loadDebtorMonetaryRecordHistoryUseCase;
  final LoadDebtorRecurringOweRecords _loadDebtorRecurringOweRecordsUseCase;
  final AddMonetaryRecordAndUpdateDebtor
  _addMonetaryRecordAndUpdateDebtorUseCase;
  final EditMonetaryRecordAndUpdateDebtor
  _editMonetaryRecordAndUpdateDebtorUseCase;
  final RemoveMonetaryRecordAndUpdateDebtor
  _removeMonetaryRecordAndUpdateDebtorUseCase;
  late Debtor _debtor;
  bool _hasDebtor = false;

  /// The loaded records, kept so that expanding a month redraws the history
  /// even when the last state was about something else (a failed undo).
  List<MonetaryRecord>? _history;
  Set<YearMonth> _expandedMonths = const {};

  /// The person's recurrences, active and ended, loaded with the history.
  /// Empty if they couldn't be loaded: the history still shows.
  List<RecurringOweRecord> _recurrences = const [];

  DebtorBloc({
    required LoadDebtors loadDebtors,
    required LoadDebtorMonetaryRecordHistory loadDebtorMonetaryRecordHistory,
    required LoadDebtorRecurringOweRecords loadDebtorRecurringOweRecords,
    required AddMonetaryRecordAndUpdateDebtor addMonetaryRecordAndUpdateDebtor,
    required EditMonetaryRecordAndUpdateDebtor
    editMonetaryRecordAndUpdateDebtor,
    required RemoveMonetaryRecordAndUpdateDebtor
    removeMonetaryRecordAndUpdateDebtor,
  }) : _loadDebtorsUseCase = loadDebtors,
       _loadDebtorMonetaryRecordHistoryUseCase =
           loadDebtorMonetaryRecordHistory,
       _loadDebtorRecurringOweRecordsUseCase = loadDebtorRecurringOweRecords,
       _addMonetaryRecordAndUpdateDebtorUseCase =
           addMonetaryRecordAndUpdateDebtor,
       _editMonetaryRecordAndUpdateDebtorUseCase =
           editMonetaryRecordAndUpdateDebtor,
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
    // A second tap on "Desfazer" can't undo twice.
    on<DebtorRecordChangeUndoRequested>(
      _undoRecordChange,
      transformer: droppable(),
    );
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

  /// "Desfazer" in the snackbar of [DebtorRecordChangeUndoRequested.change].
  /// Once undone, the page reads the person and their history again, so the
  /// balance is the one stored, recurring records created meanwhile
  /// included; a record saved here for someone else leaves the page as it
  /// is.
  FutureOr<void> _undoRecordChange(
    DebtorRecordChangeUndoRequested event,
    Emitter<DebtorState> emit,
  ) async {
    emit(const DebtorRecordUndoInProgress());
    final response = await _undo(event.change);
    response.fold((failure) => emit(const DebtorRecordUndoFailure()), (person) {
      if (person.id == _debtor.id) add(const DebtorRefreshRequested());
    });
  }

  /// Puts back what was there before [change], and returns the person with
  /// the balance they had: a new record is deleted, an edit saves the
  /// previous version back, and a deleted record is saved again under its
  /// own id, exactly as it was.
  Future<Either<Failure, Debtor>> _undo(RecordFlowResult change) async {
    switch (change) {
      case RecordAdded(:final record, :final debtor):
        return _removeMonetaryRecordAndUpdateDebtorUseCase(
          monetaryRecord: record,
          recordDebtor: debtor,
        );
      case RecordEdited(:final record, :final previous, :final debtor):
        return _editMonetaryRecordAndUpdateDebtorUseCase(
          newMonetaryRecord: previous,
          oldMonetaryRecord: record,
          recordDebtor: debtor,
        );
      case RecordDeleted(:final record, :final debtor):
        final response = await _addMonetaryRecordAndUpdateDebtorUseCase(
          monetaryRecord: record,
          recordDebtor: debtor,
        );
        return response.map((added) => added.debtor);
      // Confirmed without "Desfazer", so never asked to undo.
      case RecurrenceStarted():
        return const Left(DefaultFailure('A new recurrence is not undone'));
    }
  }
}
