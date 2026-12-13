import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:owe_me/src/core/error/failures/failures.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/domain/entities/favorite_description.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/add_favorite_description.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_credits.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/load_debtor_favorite_debts.dart';
import 'package:owe_me/src/domain/use_cases/favorite_descriptions/remove_favorite_description.dart';
import 'package:owe_me/src/domain/validation/rules/description_rules.dart';
import 'package:owe_me/src/presentation/models/drafts/record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/form_status.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/record_flow/favorite_change.dart';
import 'package:owe_me/src/presentation/models/record_flow/favorite_search.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_description_step_setup.dart';
import 'package:owe_me/src/presentation/models/validatable_field_state/validatable_field_states.dart';

part 'record_description_step_event.dart';
part 'record_description_step_state.dart';

/// The record flow's second step, "Descrição": the description, with the
/// person's favorites for this type filling the screen
/// (`docs/design/proposta.md` §3.3 and §5, artboards `AnotarDescricao*`).
///
/// The field filters the favorites. A tapped favorite becomes the
/// description and the step stays, so the user can go on typing ("Almoço" →
/// "Almoço com a Ana"); "Continuar" moves on (#88). The star saves the typed
/// text as a favorite, and "Editar" removes them; both can be undone. Where
/// the step leads is up to the page's caller (`RecordFlow`).
class RecordDescriptionStepBloc
    extends Bloc<RecordDescriptionStepEvent, RecordDescriptionStepState> {
  final LoadDebtorFavoriteDebts _loadDebtorFavoriteDebtsUseCase;
  final LoadDebtorFavoriteCredits _loadDebtorFavoriteCreditsUseCase;
  final AddFavoriteDescription _addFavoriteDescriptionUseCase;
  final RemoveFavoriteDescription _removeFavoriteDescriptionUseCase;

  RecordDescriptionStepBloc({
    required RecordDescriptionStepSetup setup,
    required LoadDebtorFavoriteDebts loadDebtorFavoriteDebts,
    required LoadDebtorFavoriteCredits loadDebtorFavoriteCredits,
    required AddFavoriteDescription addFavoriteDescription,
    required RemoveFavoriteDescription removeFavoriteDescription,
  }) : _loadDebtorFavoriteDebtsUseCase = loadDebtorFavoriteDebts,
       _loadDebtorFavoriteCreditsUseCase = loadDebtorFavoriteCredits,
       _addFavoriteDescriptionUseCase = addFavoriteDescription,
       _removeFavoriteDescriptionUseCase = removeFavoriteDescription,
       super(RecordDescriptionStepState.initial(setup)) {
    on<RecordDescriptionStepFavoritesRequested>(_loadFavorites);
    on<RecordDescriptionStepDescriptionChanged>(_changeDescription);
    on<RecordDescriptionStepFavoriteSelected>(_selectFavorite);
    // A second tap while the first is saving would save the text twice.
    on<RecordDescriptionStepStarPressed>(_toggleStar, transformer: droppable());
    on<RecordDescriptionStepEditingChanged>(_changeEditing);
    on<RecordDescriptionStepFavoriteRemoved>(_removeFavorite);
    on<RecordDescriptionStepUndoRequested>(_undo, transformer: droppable());
    on<RecordDescriptionStepContinueRequested>(_continue);
  }

  OweType get _oweType => state.setup.draft.oweType;

  /// The person's favorites of this type, the most used first.
  Future<Either<Failure, List<FavoriteDescription>>> _fetchFavorites() {
    final debtor = state.setup.debtor;
    return switch (_oweType) {
      OweType.debt => _loadDebtorFavoriteDebtsUseCase(debtor),
      OweType.credit => _loadDebtorFavoriteCreditsUseCase(debtor),
    };
  }

  FutureOr<void> _loadFavorites(
    RecordDescriptionStepFavoritesRequested event,
    Emitter<RecordDescriptionStepState> emit,
  ) async {
    final response = await _fetchFavorites();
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

  void _changeDescription(
    RecordDescriptionStepDescriptionChanged event,
    Emitter<RecordDescriptionStepState> emit,
  ) {
    emit(state.copyWith(description: _validated(event.description)));
  }

  /// The only rule is the length, and going over it is never half-typed, so
  /// its error shows at once (`DescriptionRules`).
  ValidatableDescriptionState _validated(String description) {
    final failure = DescriptionRules.validate(description);
    return ValidatableDescriptionState(
      value: description,
      failure: failure,
      showError: failure != null,
    );
  }

  /// The favorite's text, exactly as stored, becomes the description, as if
  /// it had been typed: it filters the chips and fills the star. The page
  /// puts it in the field.
  void _selectFavorite(
    RecordDescriptionStepFavoriteSelected event,
    Emitter<RecordDescriptionStepState> emit,
  ) {
    if (state.isEditingFavorites) return;

    final favorite = event.favorite;
    emit(
      state.copyWith(
        description: _validated(favorite.description),
        pickedFavorite: favorite,
      ),
    );
    emit(state.copyWith(clearPickedFavorite: true));
  }

  FutureOr<void> _toggleStar(
    RecordDescriptionStepStarPressed event,
    Emitter<RecordDescriptionStepState> emit,
  ) async {
    if (!state.isStarEnabled) return;

    final match = state.matchingFavorite;
    if (match != null) {
      await _remove(match, emit, announce: true);
    } else {
      await _saveTypedText(emit);
    }
  }

  Future<void> _saveTypedText(Emitter<RecordDescriptionStepState> emit) async {
    final saved = await _saveFavorite(state.query);
    if (saved == null) return _emitError(FavoriteChangeError.save, emit);

    // Reload rather than append: where the new favorite goes depends on how
    // many records already use its text.
    final response = await _fetchFavorites();
    final favorites = response.fold(
      (failure) => [...state.favorites, saved],
      (favorites) => favorites,
    );
    emit(
      state.copyWith(
        favorites: favorites,
        favoritesStatus: FormStatus.success,
        favoriteChange: FavoriteSaved(saved),
      ),
    );
    emit(state.copyWith(clearFavoriteChange: true));
  }

  /// The saved favorite, with its id; null if it could not be saved.
  Future<FavoriteDescription?> _saveFavorite(String description) async {
    final favorite = FavoriteDescription.create(
      description: description,
      favoriteType: _oweType,
    );
    if (favorite.isLeft()) return null;

    final response = await _addFavoriteDescriptionUseCase(
      AddFavoriteDescriptionParams(
        debtor: state.setup.debtor,
        favoriteDescription: favorite.asRight(),
      ),
    );
    return response.fold((failure) => null, (saved) => saved);
  }

  /// Removes [favorite] and, when [announce], offers to undo it.
  Future<void> _remove(
    FavoriteDescription favorite,
    Emitter<RecordDescriptionStepState> emit, {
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

  void _changeEditing(
    RecordDescriptionStepEditingChanged event,
    Emitter<RecordDescriptionStepState> emit,
  ) {
    emit(state.copyWith(isEditingFavorites: event.isEditing));
  }

  FutureOr<void> _removeFavorite(
    RecordDescriptionStepFavoriteRemoved event,
    Emitter<RecordDescriptionStepState> emit,
  ) {
    return _remove(event.favorite, emit, announce: true);
  }

  FutureOr<void> _undo(
    RecordDescriptionStepUndoRequested event,
    Emitter<RecordDescriptionStepState> emit,
  ) async {
    switch (event.change) {
      case FavoriteSaved(:final favorite):
        await _remove(favorite, emit, announce: false);
      case FavoriteRemoved(:final favorite, :final index):
        final saved = await _saveFavorite(favorite.description);
        if (saved == null) return _emitError(FavoriteChangeError.save, emit);
        // Back in its place: its records, and so its rank, didn't change.
        final favorites = [...state.favorites]
          ..insert(index.clamp(0, state.favorites.length), saved);
        emit(state.copyWith(favorites: favorites));
    }
  }

  void _emitError(
    FavoriteChangeError error,
    Emitter<RecordDescriptionStepState> emit,
  ) {
    emit(state.copyWith(favoriteChangeError: error));
    emit(state.copyWith(clearFavoriteChangeError: true));
  }

  void _continue(
    RecordDescriptionStepContinueRequested event,
    Emitter<RecordDescriptionStepState> emit,
  ) {
    final description = _validated(state.description.value);
    emit(
      state.copyWith(
        description: description,
        status: description.isValid ? FormStatus.success : FormStatus.error,
      ),
    );
    emit(state.copyWith(status: FormStatus.initial));
  }
}
