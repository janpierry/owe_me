import 'package:equatable/equatable.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/presentation/models/drafts/record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';

/// What the record flow's third step, "Confira", starts with. Built by
/// `RecordFlow`.
final class RecordReviewStepSetup extends Equatable {
  /// The person of the record, with their balance before it.
  final Debtor debtor;

  /// The debt, credit or payment to save. Its amount is set; its date, if
  /// any, is the one the step starts on (otherwise today). A new payment has
  /// no method yet: the step starts it on the last one used.
  final RecordDraft draft;

  /// The saved record being edited, or null for a new one. It is of the same
  /// family as [draft]: a debt or credit, or a payment. When set, the step
  /// saves over it: the header reads "Editar anotação", with no step
  /// indicator, and the button "Salvar".
  final MonetaryRecord? recordToEdit;

  const RecordReviewStepSetup({
    required this.debtor,
    required this.draft,
    this.recordToEdit,
  });

  bool get isEditingRecord => recordToEdit != null;

  RecordKind get kind => switch (draft) {
    OweRecordDraft(:final oweType) => RecordKind.fromOweType(oweType),
    PaymentRecordDraft() => RecordKind.theyPaidMe,
  };

  RecordReviewStepSetup copyWith({Debtor? debtor, RecordDraft? draft}) {
    return RecordReviewStepSetup(
      debtor: debtor ?? this.debtor,
      draft: draft ?? this.draft,
      recordToEdit: recordToEdit,
    );
  }

  @override
  List<Object?> get props => [debtor, draft, recordToEdit];
}
