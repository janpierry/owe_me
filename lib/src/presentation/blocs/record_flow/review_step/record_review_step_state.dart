part of 'record_review_step_bloc.dart';

final class RecordReviewStepState extends Equatable {
  /// The person and the record so far. The first two steps, opened from this
  /// one, can change them.
  final RecordReviewStepSetup setup;

  /// The day "Hoje" stands for, at midnight. No date after it can be chosen.
  final DateTime today;

  /// The record's date. "Hoje" keeps the time it was chosen at, so the day's
  /// records stay in order; other days are at midnight.
  final DateTime date;

  /// The person's favorites of this type, for the star.
  final List<FavoriteDescription> favorites;

  /// Loading [favorites]: [FormStatus.initial], then [FormStatus.success] or
  /// [FormStatus.error]. The star shows only once they are loaded.
  final FormStatus favoritesStatus;

  /// The change to announce, then back to null.
  final FavoriteChange? favoriteChange;

  /// The change that failed, then back to null.
  final FavoriteChangeError? favoriteChangeError;

  /// Saving: [FormStatus.loading], then [FormStatus.success] with [result],
  /// or [FormStatus.error].
  final FormStatus saveStatus;

  /// What was saved, once [saveStatus] is [FormStatus.success].
  final RecordFlowResult? result;

  const RecordReviewStepState({
    required this.setup,
    required this.today,
    required this.date,
    this.favorites = const [],
    this.favoritesStatus = FormStatus.initial,
    this.favoriteChange,
    this.favoriteChangeError,
    this.saveStatus = FormStatus.initial,
    this.result,
  });

  /// A new record starts on today, at [now]; a saved one on its own date.
  factory RecordReviewStepState.initial(
    RecordReviewStepSetup setup, {
    required DateTime now,
  }) {
    return RecordReviewStepState(
      setup: setup,
      today: RecordDateOption.dayOf(now),
      date: setup.draft.date ?? now,
    );
  }

  Debtor get debtor => setup.debtor;

  RecordKind get kind => setup.kind;

  bool get isEditingRecord => setup.isEditingRecord;

  /// The description, or null when the record has none.
  String? get description {
    final description = setup.draft.description?.trim();
    return description == null || description.isEmpty ? null : description;
  }

  /// The chip that is on.
  RecordDateOption get dateOption => RecordDateOption.of(date, today: today);

  /// The record as it will be saved. An edit keeps the saved record's id and
  /// where it came from (its recurrence, if any).
  Either<Failure, OweRecord> get record {
    final created = setup.draft.copyWith(date: date).toEntity();
    final recordToEdit = setup.recordToEdit;
    if (recordToEdit == null) return created;
    return created.fold(
      (failure) => Left(failure),
      (record) => recordToEdit.copyWith(
        amount: record.amount,
        description: record.description,
        removeDescription: record.description == null,
        date: record.date,
        oweType: record.oweType,
      ),
    );
  }

  /// The person's balance now and after saving; null if the record isn't
  /// valid.
  BalancePreview? get balancePreview => record.fold(
    (failure) => null,
    (record) => BalancePreview.of(
      debtor: debtor,
      record: record,
      recordToEdit: setup.recordToEdit,
    ),
  );

  /// The favorite the description already is: the star is filled.
  FavoriteDescription? get matchingFavorite {
    final description = this.description;
    return description == null ? null : favorites.matching(description);
  }

  bool get isFavorite => matchingFavorite != null;

  /// The star shows with a description, once the favorites are known.
  bool get showsStar =>
      description != null && favoritesStatus == FormStatus.success;

  /// Saving, or saved and leaving: the button stays off, so a second tap
  /// can't save twice (#23).
  bool get isSaving =>
      saveStatus == FormStatus.loading || saveStatus == FormStatus.success;

  RecordReviewStepState copyWith({
    RecordReviewStepSetup? setup,
    DateTime? today,
    DateTime? date,
    List<FavoriteDescription>? favorites,
    FormStatus? favoritesStatus,
    FavoriteChange? favoriteChange,
    bool clearFavoriteChange = false,
    FavoriteChangeError? favoriteChangeError,
    bool clearFavoriteChangeError = false,
    FormStatus? saveStatus,
    RecordFlowResult? result,
  }) {
    return RecordReviewStepState(
      setup: setup ?? this.setup,
      today: today ?? this.today,
      date: date ?? this.date,
      favorites: favorites ?? this.favorites,
      favoritesStatus: favoritesStatus ?? this.favoritesStatus,
      favoriteChange: clearFavoriteChange
          ? null
          : (favoriteChange ?? this.favoriteChange),
      favoriteChangeError: clearFavoriteChangeError
          ? null
          : (favoriteChangeError ?? this.favoriteChangeError),
      saveStatus: saveStatus ?? this.saveStatus,
      result: result ?? this.result,
    );
  }

  @override
  List<Object?> get props => [
    setup,
    today,
    date,
    favorites,
    favoritesStatus,
    favoriteChange,
    favoriteChangeError,
    saveStatus,
    result,
  ];
}
