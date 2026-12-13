import 'package:equatable/equatable.dart';
import 'package:owe_me/src/data/models/monetary_record_model.dart';
import 'package:owe_me/src/data/models/recurring_owe_record_model.dart';

/// A record a recurrence creates, and how much it changes its person's
/// balance once inserted.
class GeneratedOweRecordModel extends Equatable {
  final OweRecordModel record;
  final int balanceDeltaInCents;

  const GeneratedOweRecordModel({
    required this.record,
    required this.balanceDeltaInCents,
  });

  @override
  List<Object?> get props => [record, balanceDeltaInCents];
}

/// The records to insert for one recurrence, and the recurrence with its
/// cursor already moved past them.
class RecurrenceGenerationModel extends Equatable {
  final RecurringOweRecordModel recurrence;
  final List<GeneratedOweRecordModel> records;

  const RecurrenceGenerationModel({
    required this.recurrence,
    required this.records,
  });

  @override
  List<Object?> get props => [recurrence, records];
}
