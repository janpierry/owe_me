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

  /// The person's favorites of this type, for the star. A payment has none.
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

  /// Deleting the record being edited, as [saveStatus] does for saving.
  final FormStatus deleteStatus;

  /// What was saved or deleted, once [saveStatus] or [deleteStatus] is
  /// [FormStatus.success].
  final RecordFlowResult? result;

  /// How a new debt or credit repeats ("Repetir"). Only counts when
  /// [canRepeat].
  final RecordRepetition repetition;

  const RecordReviewStepState({
    required this.setup,
    required this.today,
    required this.date,
    this.favorites = const [],
    this.favoritesStatus = FormStatus.initial,
    this.favoriteChange,
    this.favoriteChangeError,
    this.saveStatus = FormStatus.initial,
    this.deleteStatus = FormStatus.initial,
    this.result,
    this.repetition = const NoRepetition(),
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

  bool get isPayment => kind.isPayment;

  bool get isEditingRecord => setup.isEditingRecord;

  Money get amount => setup.draft.amount ?? Money.zero;

  /// When editing, the saved amount, once the amount differs from it:
  /// "Antes: R\$ 45,00" under the new one (`EditarRegistro`).
  Money? get amountBefore {
    final saved = setup.recordToEdit?.amount.value;
    return saved == amount ? null : saved;
  }

  /// The description, or null when the record has none. Payments never
  /// have one.
  String? get description {
    final description = switch (setup.draft) {
      OweRecordDraft(:final description) => description?.trim(),
      PaymentRecordDraft() => null,
    };
    return description == null || description.isEmpty ? null : description;
  }

  /// How a payment was paid: the segment that is on. Null for a debt or
  /// credit, and for a new payment until the last method used is known.
  PaymentMethod? get paymentMethod => switch (setup.draft) {
    PaymentRecordDraft(:final paymentMethod) => paymentMethod,
    OweRecordDraft() => null,
  };

  /// The chip that is on.
  RecordDateOption get dateOption => RecordDateOption.of(date, today: today);

  /// The record as it will be saved. An edit keeps the saved record's id
  /// and, for a debt or credit, where it came from (its recurrence, if any).
  Either<Failure, MonetaryRecord> get record {
    final recordToEdit = setup.recordToEdit;
    switch (setup.draft) {
      case OweRecordDraft draft:
        final created = draft.copyWith(date: date).toEntity();
        if (recordToEdit == null) return created;
        if (recordToEdit is! OweRecord) return _familyChanged;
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
      case PaymentRecordDraft draft:
        final created = draft.copyWith(date: date).toEntity();
        if (recordToEdit == null) return created;
        if (recordToEdit is! PaymentRecord) return _familyChanged;
        return created.map((record) => record.copyWith(id: recordToEdit.id));
    }
  }

  /// A saved debt can't become a payment, nor the other way round (§7.3):
  /// the first step keeps the family when editing.
  static final Either<Failure, MonetaryRecord> _familyChanged = Left(
    InvalidDraftFailure('Uma anotação salva não muda de família.'),
  );

  /// The person's balance now and after saving; null if the record isn't
  /// valid. A repeating record dated in an earlier month counts every
  /// record created now (§3.7 C, "Data de início no passado").
  BalancePreview? get balancePreview =>
      record.fold((failure) => null, (record) {
        final preview = BalancePreview.of(
          debtor: debtor,
          record: record,
          recordToEdit: setup.recordToEdit,
        );
        final more = recordsCreatedNow - 1;
        if (preview == null || more <= 0) return preview;
        final each = record.applyAmountToTotalDebt(Money.zero).cents;
        return BalancePreview(
          now: preview.now,
          after: preview.after + Money(cents: each * more),
        );
      });

  /// Whether the record can repeat: a new debt or credit, not a payment nor
  /// a saved record (§3.7 C).
  bool get canRepeat => !isPayment && !isEditingRecord;

  /// Whether saving starts a recurrence.
  bool get repeats => canRepeat && repetition is MonthlyRepetition;

  /// The recurrence saving would start, for the review's wording (its last
  /// date, the records due now); null when the record doesn't repeat or
  /// isn't valid. It repeats on the day of [date].
  RecurringOweRecord? get recurrence {
    final repetition = this.repetition;
    if (!canRepeat || repetition is! MonthlyRepetition) return null;
    return record.fold(
      (failure) => null,
      (record) => switch (record) {
        OweRecord() => RecurringOweRecord.startingWith(
          firstRecord: record,
          debtorId: debtor.id ?? 0,
          occurrences: repetition.months,
        ).fold((failure) => null, (recurrence) => recurrence),
        PaymentRecord() => null,
      },
    );
  }

  /// How many records saving creates right away: one, or, for a repeating
  /// record dated in an earlier month, one per month since.
  int get recordsCreatedNow {
    final due = recurrence?.duePeriods(today).length ?? 1;
    return due < 1 ? 1 : due;
  }

  /// A payment that brings the balance to zero: "Saldo inteiro" under its
  /// amount (`AnotarResumoPagou`).
  bool get paysWholeBalance => isPayment && balancePreview?.after == Money.zero;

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

  /// Deleting, or deleted and leaving.
  bool get isDeleting =>
      deleteStatus == FormStatus.loading || deleteStatus == FormStatus.success;

  /// Saving or deleting: both buttons stay off, so the record can't be saved
  /// and deleted at once.
  bool get isBusy => isSaving || isDeleting;

  /// "Anotar" is on unless busy, or while a new payment's method is still
  /// loading.
  bool get canSave => !isBusy && (!isPayment || paymentMethod != null);

  /// "Excluir" shows only when editing, and is on unless busy.
  bool get canDelete => isEditingRecord && !isBusy;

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
    FormStatus? deleteStatus,
    RecordFlowResult? result,
    RecordRepetition? repetition,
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
      deleteStatus: deleteStatus ?? this.deleteStatus,
      result: result ?? this.result,
      repetition: repetition ?? this.repetition,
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
    deleteStatus,
    result,
    repetition,
  ];
}
