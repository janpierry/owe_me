import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/presentation/models/enums/balance_standing.dart';
import 'package:owe_me/src/presentation/models/home_summary.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_flow_result.dart';

part 'home_debtors_event.dart';
part 'home_debtors_state.dart';

class HomeDebtorsBloc extends Bloc<HomeDebtorsEvent, HomeDebtorsState> {
  final LoadDebtors _loadDebtorsUseCase;
  final RemoveMonetaryRecordAndUpdateDebtor
  _removeMonetaryRecordAndUpdateDebtorUseCase;

  /// The people in the database's order (insertion order).
  List<Debtor> _debtors = [];

  HomeDebtorsBloc({
    required LoadDebtors loadDebtors,
    required RemoveMonetaryRecordAndUpdateDebtor
    removeMonetaryRecordAndUpdateDebtor,
  }) : _loadDebtorsUseCase = loadDebtors,
       _removeMonetaryRecordAndUpdateDebtorUseCase =
           removeMonetaryRecordAndUpdateDebtor,
       super(HomeDebtorsInitial()) {
    on<HomeLoadDebtorsRequested>(_loadDebtors);
    on<HomeDebtorAdded>(_addDebtor);
    // A second tap on "Desfazer" can't delete twice.
    on<HomeRecordSaveUndoRequested>(_undoRecordSave, transformer: droppable());
  }

  FutureOr<void> _loadDebtors(
    HomeLoadDebtorsRequested event,
    Emitter<HomeDebtorsState> emit,
  ) async {
    // A reload keeps the list on screen until the new one arrives.
    if (state is! HomeDebtorsLoaded) emit(HomeDebtorsLoading());
    final response = await _loadDebtorsUseCase();
    response.fold((exception) => emit(HomeDebtorsError()), (debtors) {
      _debtors = debtors;
      _emitLoaded(emit);
    });
  }

  void _addDebtor(HomeDebtorAdded event, Emitter<HomeDebtorsState> emit) {
    // Closing the sheet also reloads Home (`RouteReturnListener`), and that
    // reload may already have listed them.
    if (_debtors.any((listed) => listed.id == event.debtor.id)) return;

    // A new list, not the old one grown: the state compares its list by
    // content, so a mutated list would equal the previous state and be
    // dropped. It goes last, as the database lists people in insertion order.
    _debtors = [..._debtors, event.debtor];
    _emitLoaded(emit);
  }

  /// "Desfazer" in the snackbar of a record saved from Home: deletes it, and
  /// loads the people again with the balance it had changed. If that fails,
  /// says so once and stays as it was.
  FutureOr<void> _undoRecordSave(
    HomeRecordSaveUndoRequested event,
    Emitter<HomeDebtorsState> emit,
  ) async {
    final saved = event.saved;
    final response = await _removeMonetaryRecordAndUpdateDebtorUseCase(
      monetaryRecord: saved.record,
      recordDebtor: saved.debtor,
    );
    if (response.isLeft()) {
      final current = state;
      emit(HomeRecordUndoFailed());
      emit(current);
      return;
    }
    add(HomeLoadDebtorsRequested());
  }

  void _emitLoaded(Emitter<HomeDebtorsState> emit) {
    emit(
      HomeDebtorsLoaded(
        debtors: _sortedForHome(_debtors),
        summary: HomeSummary.of(_debtors),
      ),
    );
  }

  /// The Home's order (`docs/design/proposta.md` §5, "Main"): who owes you,
  /// from the largest balance; then whom you owe, from the largest debt; then
  /// the settled. Equal balances keep the database order.
  ///
  /// [List.sort] isn't stable, so each person carries their position as the
  /// last tie-breaker.
  static List<Debtor> _sortedForHome(List<Debtor> people) {
    final positioned = people.indexed.toList()
      ..sort((a, b) {
        final (positionA, personA) = a;
        final (positionB, personB) = b;
        final byStanding = BalanceStanding.of(personA.totalDebt).index
            .compareTo(BalanceStanding.of(personB.totalDebt).index);
        if (byStanding != 0) return byStanding;
        final byAmount = personB.totalDebt.cents.abs().compareTo(
          personA.totalDebt.cents.abs(),
        );
        if (byAmount != 0) return byAmount;
        return positionA.compareTo(positionB);
      });
    return [for (final (_, person) in positioned) person];
  }
}
