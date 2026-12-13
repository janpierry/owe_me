import 'package:owe_me/src/core/error/exceptions/mapping_exceptions.dart';
import 'package:owe_me/src/data/adapters/year_month_adapter.dart';
import 'package:owe_me/src/data/models/recurring_owe_record_model.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/record_amount.dart';
import 'package:owe_me/src/domain/value_objects/recurrence_rule.dart';

class RecurringOweRecordAdapter {
  const RecurringOweRecordAdapter._();

  static RecurringOweRecordModel toModel(RecurringOweRecord entity) {
    return RecurringOweRecordModel(
      id: entity.id,
      debtorId: entity.debtorId,
      oweType: entity.oweType.name,
      amountInCents: entity.amount.value.cents,
      description: entity.description,
      startDate: entity.rule.startDate.toIso8601String(),
      dayOfMonth: entity.rule.dayOfMonth,
      occurrences: entity.rule.occurrences,
      lastGeneratedPeriod: switch (entity.lastGeneratedPeriod) {
        final period? => YearMonthAdapter.toStorage(period),
        null => null,
      },
      endedAt: entity.endedAt?.toIso8601String(),
    );
  }

  static RecurringOweRecord toEntity(RecurringOweRecordModel model) {
    DataIntegrityException invalid(String field) => DataIntegrityException(
      'Invalid $field for RecurringOweRecordModel id ${model.id}',
    );

    final amount = RecordAmount.create(Money(cents: model.amountInCents))
        .getOrElse(() => throw invalid('amountInCents ${model.amountInCents}'));

    final rule = RecurrenceRule.create(
      startDate: DateTime.parse(model.startDate),
      dayOfMonth: model.dayOfMonth,
      occurrences: model.occurrences,
    ).getOrElse(() => throw invalid('rule'));

    return RecurringOweRecord.create(
      id: model.id,
      debtorId: model.debtorId,
      oweType: OweType.values.byName(model.oweType),
      amount: amount,
      description: model.description,
      rule: rule,
      lastGeneratedPeriod: switch (model.lastGeneratedPeriod) {
        final period? => YearMonthAdapter.fromStorage(period),
        null => null,
      },
      endedAt: switch (model.endedAt) {
        final endedAt? => DateTime.parse(endedAt),
        null => null,
      },
    ).getOrElse(() => throw invalid('description'));
  }
}
