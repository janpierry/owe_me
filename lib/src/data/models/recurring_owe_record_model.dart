import 'package:owe_me/src/data/models/model.dart';

class RecurringOweRecordModel extends Model {
  final int debtorId;
  final String oweType;
  final int amountInCents;
  final String? description;
  final String startDate;
  final int dayOfMonth;
  final int? occurrences;

  /// The cursor month, stored as `YYYY-MM` so it sorts as text.
  final String? lastGeneratedPeriod;
  final String? endedAt;

  const RecurringOweRecordModel({
    required super.id,
    required this.debtorId,
    required this.oweType,
    required this.amountInCents,
    required this.description,
    required this.startDate,
    required this.dayOfMonth,
    required this.occurrences,
    required this.lastGeneratedPeriod,
    required this.endedAt,
  });

  static const table = 'recurring_owe_records';

  @override
  String get tableName => table;

  factory RecurringOweRecordModel.fromMap(Map<String, dynamic> map) {
    return RecurringOweRecordModel(
      id: map['id'],
      debtorId: map['debtor_id'],
      oweType: map['owe_type'],
      amountInCents: map['amount_in_cents'],
      description: map['description'],
      startDate: map['start_date'],
      dayOfMonth: map['day_of_month'],
      occurrences: map['occurrences'],
      lastGeneratedPeriod: map['last_generated_period'],
      endedAt: map['ended_at'],
    );
  }

  @override
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'debtor_id': debtorId,
      'owe_type': oweType,
      'amount_in_cents': amountInCents,
      'description': description,
      'start_date': startDate,
      'day_of_month': dayOfMonth,
      'occurrences': occurrences,
      'last_generated_period': lastGeneratedPeriod,
      'ended_at': endedAt,
    };
  }

  @override
  List<Object?> get props =>
      super.props +
      [
        debtorId,
        oweType,
        amountInCents,
        description,
        startDate,
        dayOfMonth,
        occurrences,
        lastGeneratedPeriod,
        endedAt,
      ];
}
