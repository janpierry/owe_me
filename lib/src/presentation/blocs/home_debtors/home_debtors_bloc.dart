import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/use_cases/debtor/load_debtors.dart';

part 'home_debtors_event.dart';
part 'home_debtors_state.dart';

class HomeDebtorsBloc extends Bloc<HomeDebtorsEvent, HomeDebtorsState> {
  final LoadDebtors _loadDebtorsUseCase;
  List<Debtor> _debtors = [];

  HomeDebtorsBloc({required LoadDebtors loadDebtors})
    : _loadDebtorsUseCase = loadDebtors,
      super(HomeDebtorsInitial()) {
    on<HomeLoadDebtorsRequested>(_loadDebtors);
    on<HomeDebtorAdded>(_addDebtor);
  }

  FutureOr<void> _loadDebtors(
    HomeLoadDebtorsRequested event,
    Emitter<HomeDebtorsState> emit,
  ) async {
    emit(HomeDebtorsLoading());
    final response = await _loadDebtorsUseCase();
    response.fold((exception) => emit(HomeDebtorsError()), (debtors) {
      _debtors = debtors;
      emit(HomeDebtorsLoaded(debtors: _debtors));
    });
  }

  FutureOr<void> _addDebtor(
    HomeDebtorAdded event,
    Emitter<HomeDebtorsState> emit,
  ) {
    // A new list, not the old one grown: the state compares its list by
    // content, so a mutated list would equal the previous state and be
    // dropped. It goes last, as the database lists people in insertion order.
    _debtors = [..._debtors, event.debtor];
    emit(HomeDebtorsLoaded(debtors: _debtors));
  }
}
