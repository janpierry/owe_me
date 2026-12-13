import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/failures.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/add_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_credits.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_debts.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/remove_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/add_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/edit_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/load_last_payment_method.dart';
import 'package:owe_me/src/domain/use_cases/monetary_record/remove_monetary_record_and_update_debtor.dart';
import 'package:owe_me/src/domain/use_cases/recurring_owe_record/add_recurring_owe_record.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/presentation/models/drafts/record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';
import 'package:owe_me/src/presentation/models/enums/record_date_option.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/record_flow/balance_preview.dart';
import 'package:owe_me/src/presentation/models/record_flow/favorite_change.dart';
import 'package:owe_me/src/presentation/models/record_flow/favorite_search.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_flow_result.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_repetition.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_review_step_setup.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_value_step_setup.dart';

part 'record_review_step_event.dart';
part 'record_review_step_state.dart';

/// The record flow's third step, "Confira": the whole record at once, its
/// date, and what it does to the person's balance, before saving
/// (`docs/design/proposta.md` §3.4 and §5, "Passo 3", artboards
/// `AnotarResumo` and `AnotarResumoPagou`).
///
/// A debt or credit also shows its description, with the favorite star; a
/// payment shows how it was paid ("Como"), starting on the last method used
/// (#45). The same step edits a saved record (`EditarRegistro`), and
/// deletes it with "Excluir". The person, type and amount, and the
/// description, are changed in the first two steps; the page opens them and
/// reports back here. Where the step leads once saved or deleted is up to its
/// caller (`RecordFlow`).
///
/// A new debt or credit can also repeat every month ("Repetir", §3.7 C):
/// it is then saved as the first record of a recurrence.
class RecordReviewStepBloc
    extends Bloc<RecordReviewStepEvent, RecordReviewStepState> {
  /// A new payment's method when there is no earlier payment to copy, or it
  /// can't be read.
  static const PaymentMethod fallbackPaymentMethod = PaymentMethod.pix;

  final AddMonetaryRecordAndUpdateDebtor
  _addMonetaryRecordAndUpdateDebtorUseCase;
  final EditMonetaryRecordAndUpdateDebtor
  _editMonetaryRecordAndUpdateDebtorUseCase;
  final RemoveMonetaryRecordAndUpdateDebtor
  _removeMonetaryRecordAndUpdateDebtorUseCase;
  final LoadDebtorFavoriteDebts _loadDebtorFavoriteDebtsUseCase;
  final LoadDebtorFavoriteCredits _loadDebtorFavoriteCreditsUseCase;
  final AddFavoriteDescription _addFavoriteDescriptionUseCase;
  final RemoveFavoriteDescription _removeFavoriteDescriptionUseCase;
  final LoadLastPaymentMethod _loadLastPaymentMethodUseCase;
  final AddRecurringOweRecord _addRecurringOweRecordUseCase;

  /// The clock for "Hoje" and "Ontem", replaced in tests.
  final DateTime Function() _now;

  RecordReviewStepBloc({
    required RecordReviewStepSetup setup,
    required AddMonetaryRecordAndUpdateDebtor addMonetaryRecordAndUpdateDebtor,
    required EditMonetaryRecordAndUpdateDebtor
    editMonetaryRecordAndUpdateDebtor,
    required RemoveMonetaryRecordAndUpdateDebtor
    removeMonetaryRecordAndUpdateDebtor,
    required LoadDebtorFavoriteDebts loadDebtorFavoriteDebts,
    required LoadDebtorFavoriteCredits loadDebtorFavoriteCredits,
    required AddFavoriteDescription addFavoriteDescription,
    required RemoveFavoriteDescription removeFavoriteDescription,
    required LoadLastPaymentMethod loadLastPaymentMethod,
    required AddRecurringOweRecord addRecurringOweRecord,
    DateTime Function() now = DateTime.now,
  }) : _addMonetaryRecordAndUpdateDebtorUseCase =
           addMonetaryRecordAndUpdateDebtor,
       _editMonetaryRecordAndUpdateDebtorUseCase =
           editMonetaryRecordAndUpdateDebtor,
       _removeMonetaryRecordAndUpdateDebtorUseCase =
           removeMonetaryRecordAndUpdateDebtor,
       _loadDebtorFavoriteDebtsUseCase = loadDebtorFavoriteDebts,
       _loadDebtorFavoriteCreditsUseCase = loadDebtorFavoriteCredits,
       _addFavoriteDescriptionUseCase = addFavoriteDescription,
       _removeFavoriteDescriptionUseCase = removeFavoriteDescription,
       _loadLastPaymentMethodUseCase = loadLastPaymentMethod,
       _addRecurringOweRecordUseCase = addRecurringOweRecord,
       _now = now,
       super(RecordReviewStepState.initial(setup, now: now())) {
    on<RecordReviewStepOpened>(_open);
    // A newer request, after the person or type changed, replaces the one in
    // flight, so stale favorites never land.
    on<RecordReviewStepFavoritesRequested>(
      _loadFavorites,
      transformer: restartable(),
    );
    on<RecordReviewStepDateOptionSelected>(_selectDateOption);
    on<RecordReviewStepDatePicked>(_pickDate);
    on<RecordReviewStepPaymentMethodSelected>(_selectPaymentMethod);
    on<RecordReviewStepValueChanged>(_changeValue);
    on<RecordReviewStepDescriptionChanged>(_changeDescription);
    on<RecordReviewStepRepetitionChosen>(_chooseRepetition);
    on<RecordReviewStepSourceRecurrenceEdited>(_updateSourceRecurrence);
    // A second tap while the first is saving would save the text twice.
    on<RecordReviewStepStarPressed>(_toggleStar, transformer: droppable());
    on<RecordReviewStepUndoRequested>(_undo, transformer: droppable());
    // A double tap on "Anotar" saves once (#23), and one on "Excluir"
    // deletes once.
    on<RecordReviewStepSaveRequested>(_save, transformer: droppable());
    on<RecordReviewStepDeleteRequested>(_delete, transformer: droppable());
  }

  /// The type of a debt or credit, which picks its favorites; null for a
  /// payment, which has none.
  OweType? get _oweType => switch (state.setup.draft) {
    OweRecordDraft(:final oweType) => oweType,
    PaymentRecordDraft() => null,
  };

  /// A debt or credit loads the person's favorites, for the star. A new
  /// payment starts on the method of the latest payment, or on
  /// [fallbackPaymentMethod].
  FutureOr<void> _open(
    RecordReviewStepOpened event,
    Emitter<RecordReviewStepState> emit,
  ) async {
    switch (state.setup.draft) {
      case OweRecordDraft():
        add(const RecordReviewStepFavoritesRequested());
      case PaymentRecordDraft(paymentMethod: null):
        final response = await _loadLastPaymentMethodUseCase();
        final method = response.fold((failure) => null, (method) => method);
        // A segment the user tapped meanwhile wins.
        if (state.paymentMethod != null) return;
        _setPaymentMethod(method ?? fallbackPaymentMethod, emit);
      case PaymentRecordDraft():
        break;
    }
  }

  FutureOr<void> _loadFavorites(
    RecordReviewStepFavoritesRequested event,
    Emitter<RecordReviewStepState> emit,
  ) async {
    final oweType = _oweType;
    if (oweType == null) return;

    final debtor = state.debtor;
    final response = await switch (oweType) {
      OweType.debt => _loadDebtorFavoriteDebtsUseCase(debtor),
      OweType.credit => _loadDebtorFavoriteCreditsUseCase(debtor),
    };
    response.fold(
      (failure) => emit(state.copyWith(favoritesStatus: FormStatus.error)),
      (favorites) => emit(
        state.copyWith(
          favorites: favorites,
          favoritesStatus: FormStatus.success,
        ),
      ),
    );
  }

  void _selectDateOption(
    RecordReviewStepDateOptionSelected event,
    Emitter<RecordReviewStepState> emit,
  ) {
    final now = _now();
    final today = RecordDateOption.dayOf(now);
    final day = switch (event.option) {
      RecordDateOption.today => today,
      RecordDateOption.yesterday => RecordDateOption.dayBefore(today),
      // Comes from the picker, as a [RecordReviewStepDatePicked].
      RecordDateOption.other => null,
    };
    if (day != null) _setDay(day, now: now, emit: emit);
  }

  void _pickDate(
    RecordReviewStepDatePicked event,
    Emitter<RecordReviewStepState> emit,
  ) {
    final now = _now();
    final day = RecordDateOption.dayOf(event.date);
    // The picker already stops at today; this guards the rule itself.
    if (day.isAfter(RecordDateOption.dayOf(now))) return;
    _setDay(day, now: now, emit: emit);
  }

  /// Moves the record to [day]. Today takes the current time; another day
  /// starts at midnight. The day it is already on keeps its time, so
  /// tapping the chip that is on changes nothing.
  void _setDay(
    DateTime day, {
    required DateTime now,
    required Emitter<RecordReviewStepState> emit,
  }) {
    final today = RecordDateOption.dayOf(now);
    final keepsDay = RecordDateOption.dayOf(state.date) == day;
    emit(
      state.copyWith(
        today: today,
        date: keepsDay ? state.date : (day == today ? now : day),
      ),
    );
  }

  void _selectPaymentMethod(
    RecordReviewStepPaymentMethodSelected event,
    Emitter<RecordReviewStepState> emit,
  ) => _setPaymentMethod(event.method, emit);

  void _setPaymentMethod(
    PaymentMethod method,
    Emitter<RecordReviewStepState> emit,
  ) {
    final draft = state.setup.draft;
    if (draft is! PaymentRecordDraft) return;

    emit(
      state.copyWith(
        setup: state.setup.copyWith(
          draft: draft.copyWith(paymentMethod: method),
        ),
      ),
    );
  }

  void _changeValue(
    RecordReviewStepValueChanged event,
    Emitter<RecordReviewStepState> emit,
  ) {
    final result = event.result;
    final setup = state.setup;
    // The first step keeps a review on debts and credits, or on payments,
    // so the draft stays of its family.
    final RecordDraft? draft = switch ((setup.draft, result.kind.oweType)) {
      (OweRecordDraft draft, final OweType oweType) => draft.copyWith(
        amount: result.amount,
        oweType: oweType,
      ),
      (PaymentRecordDraft draft, null) => draft.copyWith(amount: result.amount),
      _ => null,
    };
    if (draft == null) return;

    emit(
      state.copyWith(
        setup: setup.copyWith(debtor: result.debtor, draft: draft),
      ),
    );
    // The favorites are the person's, of this type.
    add(const RecordReviewStepFavoritesRequested());
  }

  void _changeDescription(
    RecordReviewStepDescriptionChanged event,
    Emitter<RecordReviewStepState> emit,
  ) {
    final draft = state.setup.draft;
    if (draft is! OweRecordDraft) return;

    final description = event.description?.trim();
    emit(
      state.copyWith(
        setup: state.setup.copyWith(
          draft: description == null || description.isEmpty
              // copyWith(description: null) would keep the previous one.
              ? draft.copyWith(removeDescription: true)
              : draft.copyWith(description: description),
        ),
      ),
    );
    // The description step can save and remove favorites.
    add(const RecordReviewStepFavoritesRequested());
  }

  FutureOr<void> _toggleStar(
    RecordReviewStepStarPressed event,
    Emitter<RecordReviewStepState> emit,
  ) async {
    final description = state.description;
    final oweType = _oweType;
    if (!state.showsStar || description == null || oweType == null) return;

    final match = state.matchingFavorite;
    if (match != null) {
      await _remove(match, emit, announce: true);
      return;
    }
    final saved = await _saveFavorite(description, oweType);
    if (saved == null) return _emitError(FavoriteChangeError.save, emit);
    emit(
      state.copyWith(
        favorites: [...state.favorites, saved],
        favoriteChange: FavoriteSaved(saved),
      ),
    );
    emit(state.copyWith(clearFavoriteChange: true));
  }

  /// The saved favorite, with its id; null if it could not be saved.
  Future<FavoriteDescription?> _saveFavorite(
    String description,
    OweType oweType,
  ) async {
    final favorite = FavoriteDescription.create(
      description: description,
      favoriteType: oweType,
    );
    return favorite.fold((failure) async => null, (favorite) async {
      final response = await _addFavoriteDescriptionUseCase(
        AddFavoriteDescriptionParams(
          debtor: state.debtor,
          favoriteDescription: favorite,
        ),
      );
      return response.fold((failure) => null, (saved) => saved);
    });
  }

  /// Removes [favorite] and, when [announce], offers to undo it.
  Future<void> _remove(
    FavoriteDescription favorite,
    Emitter<RecordReviewStepState> emit, {
    required bool announce,
  }) async {
    final response = await _removeFavoriteDescriptionUseCase(favorite);
    if (response.isLeft()) return _emitError(FavoriteChangeError.remove, emit);

    final index = state.favorites.indexOf(favorite);
    emit(
      state.copyWith(
        favorites: [
          for (final other in state.favorites)
            if (other != favorite) other,
        ],
        favoriteChange: announce
            ? FavoriteRemoved(favorite, index: index < 0 ? 0 : index)
            : null,
      ),
    );
    if (announce) emit(state.copyWith(clearFavoriteChange: true));
  }

  FutureOr<void> _undo(
    RecordReviewStepUndoRequested event,
    Emitter<RecordReviewStepState> emit,
  ) async {
    switch (event.change) {
      case FavoriteSaved(:final favorite):
        await _remove(favorite, emit, announce: false);
      case FavoriteRemoved(:final favorite, :final index):
        final saved = await _saveFavorite(
          favorite.description,
          favorite.favoriteType,
        );
        if (saved == null) return _emitError(FavoriteChangeError.save, emit);
        final favorites = [...state.favorites]
          ..insert(index.clamp(0, state.favorites.length), saved);
        emit(state.copyWith(favorites: favorites));
    }
  }

  void _emitError(
    FavoriteChangeError error,
    Emitter<RecordReviewStepState> emit,
  ) {
    emit(state.copyWith(favoriteChangeError: error));
    emit(state.copyWith(clearFavoriteChangeError: true));
  }

  /// "Pronto" in the "Repetir" sheet. Only a new debt or credit repeats.
  void _updateSourceRecurrence(
    RecordReviewStepSourceRecurrenceEdited event,
    Emitter<RecordReviewStepState> emit,
  ) {
    if (state.setup.sourceRecurrence == null) return;
    emit(
      state.copyWith(
        setup: state.setup.copyWith(sourceRecurrence: event.recurrence),
      ),
    );
  }

  void _chooseRepetition(
    RecordReviewStepRepetitionChosen event,
    Emitter<RecordReviewStepState> emit,
  ) {
    if (!state.canRepeat) return;
    emit(state.copyWith(repetition: event.repetition));
  }

  FutureOr<void> _save(
    RecordReviewStepSaveRequested event,
    Emitter<RecordReviewStepState> emit,
  ) async {
    if (state.isBusy) return;
    emit(state.copyWith(saveStatus: FormStatus.loading));

    final record = state.record.fold((failure) => null, (record) => record);
    if (record == null) {
      emit(state.copyWith(saveStatus: FormStatus.error));
      return;
    }

    final recordToEdit = state.setup.recordToEdit;
    final repetition = state.repetition;
    final Either<Failure, RecordFlowResult> response = switch ((
      record,
      repetition,
    )) {
      // The first record of a recurrence; one dated in an earlier month
      // brings the months since along.
      (OweRecord record, MonthlyRepetition(:final months))
          when state.canRepeat =>
        (await _addRecurringOweRecordUseCase(
          firstRecord: record,
          recordDebtor: state.debtor,
          occurrences: months,
          today: _now(),
        )).map((debtor) => RecurrenceStarted(record: record, debtor: debtor)),
      _ => await _saveOnce(record, recordToEdit),
    };
    response.fold(
      (failure) => emit(state.copyWith(saveStatus: FormStatus.error)),
      (result) =>
          emit(state.copyWith(saveStatus: FormStatus.success, result: result)),
    );
  }

  /// "Excluir": deletes the saved record, with no dialog; "Desfazer" on the
  /// next screen puts it back (`RegistroExcluido`). What is deleted is the
  /// record as saved, whatever was changed here.
  FutureOr<void> _delete(
    RecordReviewStepDeleteRequested event,
    Emitter<RecordReviewStepState> emit,
  ) async {
    final recordToEdit = state.setup.recordToEdit;
    if (recordToEdit == null || state.isBusy) return;
    emit(state.copyWith(deleteStatus: FormStatus.loading));

    final response = await _removeMonetaryRecordAndUpdateDebtorUseCase(
      monetaryRecord: recordToEdit,
      recordDebtor: state.debtor,
    );
    response.fold(
      (failure) => emit(state.copyWith(deleteStatus: FormStatus.error)),
      (debtor) => emit(
        state.copyWith(
          deleteStatus: FormStatus.success,
          result: RecordDeleted(record: recordToEdit, debtor: debtor),
        ),
      ),
    );
  }

  /// Saves [record] as a new one, with the id it gets so that "Desfazer"
  /// can delete it, or over [recordToEdit], which "Desfazer" saves back.
  Future<Either<Failure, RecordFlowResult>> _saveOnce(
    MonetaryRecord record,
    MonetaryRecord? recordToEdit,
  ) async {
    if (recordToEdit == null) {
      final response = await _addMonetaryRecordAndUpdateDebtorUseCase(
        monetaryRecord: record,
        recordDebtor: state.debtor,
      );
      return response.map(
        (added) => RecordAdded(record: added.record, debtor: added.debtor),
      );
    }
    final response = await _editMonetaryRecordAndUpdateDebtorUseCase(
      newMonetaryRecord: record,
      oldMonetaryRecord: recordToEdit,
      recordDebtor: state.debtor,
    );
    return response.map(
      (debtor) =>
          RecordEdited(record: record, previous: recordToEdit, debtor: debtor),
    );
  }
}
