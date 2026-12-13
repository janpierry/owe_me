part of 'record_draft.dart';

/// A debt or credit ("Me deve" or "Eu devo") in the record flow.
final class OweRecordDraft extends RecordDraft {
  @override
  final Money? amount;
  final String? description;
  @override
  final DateTime? date;
  final OweType oweType;

  OweRecordDraft({
    this.amount,
    this.description,
    this.date,
    required this.oweType,
  });

  /// The draft of an existing record, so editing starts on the review with
  /// every field filled in. The inverse of [toEntity], except for the id: the
  /// review keeps it from the record being edited.
  OweRecordDraft.fromEntity(OweRecord record)
    : this(
        amount: record.amount.value,
        description: record.description,
        date: record.date,
        oweType: record.oweType,
      );

  OweRecordDraft copyWith({
    Money? amount,
    bool removeAmount = false,
    String? description,
    bool removeDescription = false,
    DateTime? date,
    bool removeDate = false,
    OweType? oweType,
  }) {
    return OweRecordDraft(
      amount: removeAmount ? null : (amount ?? this.amount),
      description: removeDescription ? null : (description ?? this.description),
      date: removeDate ? null : (date ?? this.date),
      oweType: oweType ?? this.oweType,
    );
  }

  @override
  Either<InvalidDraftFailure, OweRecord> toEntity() {
    final amount = RecordAmount.create(this.amount ?? Money(cents: 0));
    if (amount.isLeft()) {
      return Left(InvalidDraftFailure('Valor inválido: ${this.amount}'));
    }
    if (date == null) {
      return Left(InvalidDraftFailure('Data é obrigatória'));
    }

    return OweRecord.create(
      id: null, // ID will be assigned when saved in database
      amount: amount.asRight(),
      description: description,
      date: date!,
      oweType: oweType,
    ).fold(
      (failure) => Left(InvalidDraftFailure(failure.uiMessage)),
      (record) => Right(record),
    );
  }
}
