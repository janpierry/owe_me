import 'package:dartz/dartz.dart';
import 'package:owe_me/src/core/presentation/extensions/dartz_extensions.dart';
import 'package:owe_me/src/core/presentation/extensions/failure_extensions.dart';
import 'package:owe_me/src/core/presentation/failures.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/enums/payment_method.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';

part 'owe_record_draft.dart';
part 'payment_record_draft.dart';

/// A record as the record flow collects it, before it is saved: a debt or
/// credit ([OweRecordDraft]) or a payment ([PaymentRecordDraft]). Any field
/// may still be missing; [toEntity] checks them.
sealed class RecordDraft {
  const RecordDraft();

  /// The draft of a saved [record], so editing starts with every field
  /// filled in.
  factory RecordDraft.fromEntity(MonetaryRecord record) => switch (record) {
    OweRecord() => OweRecordDraft.fromEntity(record),
    PaymentRecord() => PaymentRecordDraft.fromEntity(record),
  };

  Money? get amount;

  DateTime? get date;

  /// The record, once every field it needs is set. It has no id: a new
  /// record gets one when saved, and an edit keeps the saved record's.
  Either<InvalidDraftFailure, MonetaryRecord> toEntity();
}
