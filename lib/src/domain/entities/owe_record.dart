part of 'monetary_record.dart';

class OweRecord extends MonetaryRecord {
  final String? description;
  final OweType oweType;

  /// The recurrence that created this record. `null` for a record the user
  /// added directly, and for a recurrence's record before the recurrence is
  /// saved (the repository links them when it saves both).
  final int? recurrenceId;

  /// The month this record stands for in its recurrence; `null` for a record
  /// the user added directly. Unique per recurrence, which is what keeps
  /// creating due records idempotent.
  final YearMonth? recurrencePeriod;

  const OweRecord._({
    required super.id,
    required super.amount,
    required super.date,
    required this.description,
    required this.oweType,
    required this.recurrenceId,
    required this.recurrencePeriod,
  });

  static Either<OweRecordValidationFailure, OweRecord> create({
    required int? id,
    required RecordAmount amount,
    required DateTime date,
    required String? description,
    required OweType oweType,
    int? recurrenceId,
    YearMonth? recurrencePeriod,
  }) {
    if (description != null) {
      final failure = DescriptionRules.validate(description);
      if (failure != null) {
        return Left(OweRecordValidationFailure(failure));
      }
    }
    return Right(
      OweRecord._(
        id: id,
        amount: amount,
        date: date,
        description: description,
        oweType: oweType,
        recurrenceId: recurrenceId,
        recurrencePeriod: recurrencePeriod,
      ),
    );
  }

  @override
  Money applyAmountToTotalDebt(Money totalDebt) {
    return switch (oweType) {
      OweType.debt => totalDebt + amount.value,
      OweType.credit => totalDebt - amount.value,
    };
  }

  @override
  Money revertAmountFromTotalDebt(Money totalDebt) {
    return switch (oweType) {
      OweType.debt => totalDebt - amount.value,
      OweType.credit => totalDebt + amount.value,
    };
  }

  @override
  OweRecord withId(int id) {
    return OweRecord._(
      id: id,
      amount: amount,
      date: date,
      description: description,
      oweType: oweType,
      recurrenceId: recurrenceId,
      recurrencePeriod: recurrencePeriod,
    );
  }

  // copyWith re-validates through [create] so no mutation can produce a broken
  // entity (the always-valid invariant). Returns Either accordingly. The
  // recurrence link is kept: editing a record never changes where it came from.
  Either<OweRecordValidationFailure, OweRecord> copyWith({
    int? id,
    bool removeId = false,
    RecordAmount? amount,
    String? description,
    bool removeDescription = false,
    DateTime? date,
    OweType? oweType,
  }) {
    return create(
      id: removeId ? null : (id ?? this.id),
      amount: amount ?? this.amount,
      description: removeDescription ? null : (description ?? this.description),
      date: date ?? this.date,
      oweType: oweType ?? this.oweType,
      recurrenceId: recurrenceId,
      recurrencePeriod: recurrencePeriod,
    );
  }

  @override
  List<Object?> get props =>
      super.props + [description, oweType, recurrenceId, recurrencePeriod];
}
