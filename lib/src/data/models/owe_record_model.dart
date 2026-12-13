part of 'monetary_record_model.dart';

class OweRecordModel extends MonetaryRecordModel {
  final String? description;
  final String oweType;
  final int? recurrenceId;

  /// The recurrence month, stored as `YYYY-MM`.
  final String? recurrencePeriod;

  const OweRecordModel({
    required super.id,
    required super.debtorId,
    required super.amountInCents,
    required super.date,
    required this.description,
    required this.oweType,
    this.recurrenceId,
    this.recurrencePeriod,
  });

  static const table = 'owe_records';

  @override
  String get tableName => table;

  factory OweRecordModel.fromMap(Map<String, dynamic> map) {
    return OweRecordModel(
      id: map['id'],
      debtorId: map['debtor_id'],
      amountInCents: map['amount_in_cents'],
      description: map['description'],
      date: map['date'],
      oweType: map['owe_type'],
      recurrenceId: map['recurrence_id'],
      recurrencePeriod: map['recurrence_period'],
    );
  }

  @override
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'debtor_id': debtorId,
      'amount_in_cents': amountInCents,
      'description': description,
      'date': date,
      'owe_type': oweType,
      'recurrence_id': recurrenceId,
      'recurrence_period': recurrencePeriod,
    };
  }

  @override
  List<Object?> get props =>
      super.props + [description, oweType, recurrenceId, recurrencePeriod];
}
