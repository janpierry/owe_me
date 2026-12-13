part of 'recurring_records_bloc.dart';

final class RecurringRecordsState extends Equatable {
  /// Whose recurrences these are.
  final Debtor debtor;

  /// [FormStatus.loading] while the first load runs, then
  /// [FormStatus.success] or [FormStatus.error].
  final FormStatus status;

  /// Every recurrence of [debtor], active and ended, oldest first.
  final List<RecurringOweRecord> recurrences;

  /// When the list loaded: a date in this year leaves out the year.
  final DateTime today;

  const RecurringRecordsState({
    required this.debtor,
    required this.today,
    this.status = FormStatus.initial,
    this.recurrences = const [],
  });

  /// "Ativa": still creating records.
  List<RecurringOweRecord> get active => [
    for (final recurrence in recurrences)
      if (recurrence.isActive) recurrence,
  ];

  /// "Encerrada": ended by the user, or every record it allows created.
  List<RecurringOweRecord> get ended => [
    for (final recurrence in recurrences)
      if (!recurrence.isActive) recurrence,
  ];

  RecurringRecordsState copyWith({
    FormStatus? status,
    List<RecurringOweRecord>? recurrences,
    DateTime? today,
  }) {
    return RecurringRecordsState(
      debtor: debtor,
      today: today ?? this.today,
      status: status ?? this.status,
      recurrences: recurrences ?? this.recurrences,
    );
  }

  @override
  List<Object?> get props => [debtor, status, recurrences, today];
}
