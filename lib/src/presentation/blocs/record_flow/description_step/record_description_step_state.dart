part of 'record_description_step_bloc.dart';

/// A change to the favorites that the page announces in a snackbar with
/// "Desfazer".
sealed class FavoriteChange extends Equatable {
  final FavoriteDescription favorite;

  const FavoriteChange(this.favorite);

  @override
  List<Object?> get props => [favorite];
}

/// [favorite] was saved, with its new id. Undoing removes it.
final class FavoriteSaved extends FavoriteChange {
  const FavoriteSaved(super.favorite);
}

/// [favorite] was removed from [index] of the list. Undoing saves it again,
/// back in its place.
final class FavoriteRemoved extends FavoriteChange {
  final int index;

  const FavoriteRemoved(super.favorite, {required this.index});

  @override
  List<Object?> get props => [favorite, index];
}

/// Which change to the favorites could not be saved.
enum FavoriteChangeError { save, remove }

final class RecordDescriptionStepState extends Equatable {
  final RecordDescriptionStepSetup setup;

  /// The text of the field, checked by `DescriptionRules` as it is typed.
  final ValidatableDescriptionState description;

  /// The person's favorites of this type, the most used first.
  final List<FavoriteDescription> favorites;

  /// Loading [favorites]: [FormStatus.loading], then [FormStatus.success] or
  /// [FormStatus.error].
  final FormStatus favoritesStatus;

  /// "Editar" mode: the chips show a ✕, and the field and "Continuar" hide.
  final bool isEditingFavorites;

  /// The change to announce, then back to null.
  final FavoriteChange? favoriteChange;

  /// The change that failed, then back to null.
  final FavoriteChangeError? favoriteChangeError;

  /// The outcome of the last "Continuar" or favorite tap:
  /// [FormStatus.success] or [FormStatus.error], then back to
  /// [FormStatus.initial].
  final FormStatus status;

  const RecordDescriptionStepState({
    required this.setup,
    required this.description,
    this.favorites = const [],
    this.favoritesStatus = FormStatus.loading,
    this.isEditingFavorites = false,
    this.favoriteChange,
    this.favoriteChangeError,
    this.status = FormStatus.initial,
  });

  factory RecordDescriptionStepState.initial(RecordDescriptionStepSetup setup) {
    final description = setup.draft.description ?? '';
    final failure = DescriptionRules.validate(description);
    return RecordDescriptionStepState(
      setup: setup,
      description: ValidatableDescriptionState(
        value: description,
        failure: failure,
        showError: failure != null,
      ),
    );
  }

  RecordKind get kind => setup.kind;

  /// The description as it will be saved: without surrounding spaces.
  String get query => description.value.trim();

  /// Whether the typed text narrows the chips down (`AnotarDescricaoBusca`).
  /// Editing shows every favorite.
  bool get isFiltering => !isEditingFavorites && query.isNotEmpty;

  /// The chips to show: while filtering, the favorites that contain the
  /// typed text, ignoring case and accents ("acai" finds "Açaí").
  List<FavoriteDescription> get visibleFavorites {
    if (!isFiltering) return favorites;
    final key = _searchKey(query);
    return [
      for (final favorite in favorites)
        if (_searchKey(favorite.description).contains(key)) favorite,
    ];
  }

  /// The favorite the typed text already is, ignoring case and accents: its
  /// chip shows a ✓ and the star is filled.
  FavoriteDescription? get matchingFavorite {
    if (query.isEmpty) return null;
    final key = _searchKey(query);
    return favorites
        .where((favorite) => _searchKey(favorite.description) == key)
        .firstOrNull;
  }

  bool isSelected(FavoriteDescription favorite) => matchingFavorite == favorite;

  /// Whether the text is a favorite: the star is filled.
  bool get isFavorite => matchingFavorite != null;

  /// The star is off with nothing to save: an empty field, or text too long
  /// to be a favorite.
  bool get isStarEnabled =>
      isFavorite || (query.isNotEmpty && description.isValid);

  /// What "Continuar" hands on: the draft with the trimmed description, or
  /// none when the field is empty. Only meaningful when [description] is
  /// valid.
  OweRecordDraft get result => query.isEmpty
      // copyWith(description: null) would keep the previous one.
      ? setup.draft.copyWith(removeDescription: true)
      : setup.draft.copyWith(description: query);

  RecordDescriptionStepState copyWith({
    ValidatableDescriptionState? description,
    List<FavoriteDescription>? favorites,
    FormStatus? favoritesStatus,
    bool? isEditingFavorites,
    FavoriteChange? favoriteChange,
    bool clearFavoriteChange = false,
    FavoriteChangeError? favoriteChangeError,
    bool clearFavoriteChangeError = false,
    FormStatus? status,
  }) {
    return RecordDescriptionStepState(
      setup: setup,
      description: description ?? this.description,
      favorites: favorites ?? this.favorites,
      favoritesStatus: favoritesStatus ?? this.favoritesStatus,
      isEditingFavorites: isEditingFavorites ?? this.isEditingFavorites,
      favoriteChange: clearFavoriteChange
          ? null
          : (favoriteChange ?? this.favoriteChange),
      favoriteChangeError: clearFavoriteChangeError
          ? null
          : (favoriteChangeError ?? this.favoriteChangeError),
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [
    setup,
    description,
    favorites,
    favoritesStatus,
    isEditingFavorites,
    favoriteChange,
    favoriteChangeError,
    status,
  ];
}

/// [text] as the search compares it: trimmed, lower case, without accents.
String _searchKey(String text) => text.trim().toLowerCase().removeDiacritics();
