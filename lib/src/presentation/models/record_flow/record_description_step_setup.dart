import 'package:equatable/equatable.dart';
import 'package:owe_me/src/domain/entities/debtor.dart';
import 'package:owe_me/src/presentation/models/drafts/owe_record_draft.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';

/// What the record flow's description step starts with. Built by
/// `RecordFlow`.
final class RecordDescriptionStepSetup extends Equatable {
  /// The person of the record: the summary line shows them, and the
  /// favorites are theirs.
  final Debtor debtor;

  /// The debt or credit so far. Its type picks the favorites, and its
  /// description, if any, fills the field.
  final OweRecordDraft draft;

  /// Whether the record is already saved: the header then reads "Editar
  /// anotação", with no step indicator, as in the first step.
  final bool isEditingRecord;

  const RecordDescriptionStepSetup({
    required this.debtor,
    required this.draft,
    this.isEditingRecord = false,
  });

  RecordKind get kind => RecordKind.fromOweType(draft.oweType);

  @override
  List<Object?> get props => [debtor, draft, isEditingRecord];
}
