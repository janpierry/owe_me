import 'package:equatable/equatable.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/presentation/models/drafts/owe_record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';

/// What the record flow's third step, "Confira", starts with. Built by
/// `RecordFlow`.
final class RecordReviewStepSetup extends Equatable {
  /// The person of the record, with their balance before it.
  final Debtor debtor;

  /// The debt or credit to save. Its amount is set; its date, if any, is the
  /// one the step starts on (otherwise today).
  final OweRecordDraft draft;

  /// The saved record being edited, or null for a new one. When set, the step
  /// saves over it: the header reads "Editar anotação", with no step
  /// indicator, and the button "Salvar".
  final OweRecord? recordToEdit;

  const RecordReviewStepSetup({
    required this.debtor,
    required this.draft,
    this.recordToEdit,
  });

  bool get isEditingRecord => recordToEdit != null;

  RecordKind get kind => RecordKind.fromOweType(draft.oweType);

  RecordReviewStepSetup copyWith({Debtor? debtor, OweRecordDraft? draft}) {
    return RecordReviewStepSetup(
      debtor: debtor ?? this.debtor,
      draft: draft ?? this.draft,
      recordToEdit: recordToEdit,
    );
  }

  @override
  List<Object?> get props => [debtor, draft, recordToEdit];
}
