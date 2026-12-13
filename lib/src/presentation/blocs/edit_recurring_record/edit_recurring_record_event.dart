part of 'edit_recurring_record_bloc.dart';

sealed class EditRecurringRecordEvent extends Equatable {
  const EditRecurringRecordEvent();

  @override
  List<Object?> get props => [];
}

/// "Valor" was typed.
final class EditRecurringRecordAmountChanged extends EditRecurringRecordEvent {
  final Money amount;

  const EditRecurringRecordAmountChanged({required this.amount});

  @override
  List<Object?> get props => [amount];
}

/// "Descrição" was typed. Empty means none.
final class EditRecurringRecordDescriptionChanged
    extends EditRecurringRecordEvent {
  final String description;

  const EditRecurringRecordDescriptionChanged({required this.description});

  @override
  List<Object?> get props => [description];
}

/// "Dia do mês" was typed: the text of the field, which may be empty.
final class EditRecurringRecordDayChanged extends EditRecurringRecordEvent {
  final String text;

  const EditRecurringRecordDayChanged({required this.text});

  @override
  List<Object?> get props => [text];
}

/// "Até quando": "Sem fim" ([hasEnd] false) or "Por meses" (true).
final class EditRecurringRecordEndChanged extends EditRecurringRecordEvent {
  final bool hasEnd;

  const EditRecurringRecordEndChanged({required this.hasEnd});

  @override
  List<Object?> get props => [hasEnd];
}

/// − or + on the months, with "Por meses".
final class EditRecurringRecordMonthsChanged extends EditRecurringRecordEvent {
  final int months;

  const EditRecurringRecordMonthsChanged({required this.months});

  @override
  List<Object?> get props => [months];
}

/// "Salvar".
final class EditRecurringRecordSaveRequested extends EditRecurringRecordEvent {
  const EditRecurringRecordSaveRequested();
}

/// "Encerrar", once confirmed.
final class EditRecurringRecordEndRequested extends EditRecurringRecordEvent {
  const EditRecurringRecordEndRequested();
}
