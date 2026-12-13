part of 'edit_recurring_record_bloc.dart';

typedef ValidatableDayOfMonthState =
    ValidatableFieldState<int?, RecurrenceValidationFailure>;

enum EditRecurringRecordStatus {
  /// The user is changing the fields.
  editing,

  /// The new terms are being saved.
  saving,

  /// Saved: the page closes with [EditRecurringRecordState.result].
  saved,

  /// Saving failed for a reason other than the fields.
  saveFailed,

  /// The recurrence is being ended.
  ending,

  /// Ended: the page closes with [EditRecurringRecordState.result].
  ended,

  /// Ending failed.
  endFailed,
}

final class EditRecurringRecordState extends Equatable {
  /// Where "Por meses" starts when the recurrence had no end, unless more
  /// months than that were already created.
  static const int defaultMonths = 12;

  /// The recurrence as it is saved.
  final RecurringOweRecord recurrence;

  final ValidatableAmountState amount;
  final ValidatableDescriptionState description;

  /// "Dia do mês"; null while the field is empty or not a number.
  final ValidatableDayOfMonthState day;

  /// "Até quando": "Por meses" (true) or "Sem fim".
  final bool hasEnd;

  /// The months with "Por meses": every record in total, the ones already
  /// created included.
  final int months;

  final EditRecurringRecordStatus status;

  /// The saved or ended recurrence, once [status] says so.
  final RecurringOweRecord? result;

  /// When the page opened: a date in this year leaves out the year.
  final DateTime today;

  const EditRecurringRecordState({
    required this.recurrence,
    required this.amount,
    required this.description,
    required this.day,
    required this.hasEnd,
    required this.months,
    required this.today,
    this.status = EditRecurringRecordStatus.editing,
    this.result,
  });

  /// The form filled in with [recurrence] as it is.
  factory EditRecurringRecordState.initial(
    RecurringOweRecord recurrence, {
    required DateTime today,
  }) {
    final occurrences = recurrence.rule.occurrences;
    return EditRecurringRecordState(
      recurrence: recurrence,
      amount: ValidatableAmountState(value: recurrence.amount.value),
      description: ValidatableDescriptionState(
        value: recurrence.description ?? '',
      ),
      day: validatedDay(recurrence.rule.dayOfMonth),
      hasEnd: occurrences != null,
      today: today,
      months:
          occurrences ?? math.max(defaultMonths, recurrence.generatedCount + 1),
    );
  }

  /// [day] checked by [RecurrenceRules]; no number is out of range too.
  static ValidatableDayOfMonthState validatedDay(
    int? day, {
    bool showError = false,
  }) {
    return ValidatableDayOfMonthState(
      value: day,
      failure: day == null
          ? const RecurrenceDayOfMonthOutOfRangeFailure()
          : RecurrenceRules.validate(dayOfMonth: day, occurrences: null),
      showError: showError,
    );
  }

  /// The description to save: trimmed, or null when empty.
  String? get trimmedDescription {
    final description = this.description.value.trim();
    return description.isEmpty ? null : description;
  }

  /// The limit to save: [months] with "Por meses", none with "Sem fim".
  int? get occurrences => hasEnd ? months : null;

  bool get isValid => amount.isValid && description.isValid && day.isValid;

  /// Saving or ending, or done and leaving: the buttons stay off.
  bool get isBusy => switch (status) {
    EditRecurringRecordStatus.saving ||
    EditRecurringRecordStatus.saved ||
    EditRecurringRecordStatus.ending ||
    EditRecurringRecordStatus.ended => true,
    _ => false,
  };

  /// How many records were already created; they keep their terms.
  int get recordedCount => recurrence.generatedCount;

  /// The fewest months "Por meses" allows: [RecurrenceRules.minOccurrences],
  /// and never fewer than the records already created. As many ends it now.
  int get minMonths => math.max(RecurrenceRules.minOccurrences, recordedCount);

  /// The rule with the day typed, or the saved one while the day isn't
  /// valid.
  RecurrenceRule get _editedRule {
    final day = this.day.value;
    if (day == null || !this.day.isValid) return recurrence.rule;
    return recurrence.rule
        .copyWith(dayOfMonth: day)
        .fold((failure) => recurrence.rule, (rule) => rule);
  }

  /// The date of the next record, on the day typed: where the changes
  /// start. Null when the recurrence creates no more records.
  DateTime? get nextDate {
    final next = recurrence.nextPeriod;
    return next == null ? null : _editedRule.dateFor(next);
  }

  /// With "Por meses", the date of the last record.
  DateTime? get lastDate {
    if (!hasEnd) return null;
    final rule = _editedRule;
    return rule.dateFor(rule.startPeriod.plusMonths(months - 1));
  }

  /// Whether the limit chosen is already reached: saving ends it.
  bool get endsNow => hasEnd && months == recordedCount;

  /// The months already created, first and last, for "(outubro a
  /// dezembro)"; null before the first.
  (YearMonth, YearMonth)? get recordedMonths {
    final last = recurrence.lastGeneratedPeriod;
    return last == null ? null : (recurrence.rule.startPeriod, last);
  }

  /// Every field's message shows, as after a failed "Salvar".
  EditRecurringRecordState withErrorsShown() => copyWith(
    amount: amount.copyWith(showError: true),
    description: description.copyWith(showError: true),
    day: day.copyWith(showError: true),
  );

  EditRecurringRecordState copyWith({
    ValidatableAmountState? amount,
    ValidatableDescriptionState? description,
    ValidatableDayOfMonthState? day,
    bool? hasEnd,
    int? months,
    EditRecurringRecordStatus? status,
    RecurringOweRecord? result,
  }) {
    return EditRecurringRecordState(
      recurrence: recurrence,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      day: day ?? this.day,
      hasEnd: hasEnd ?? this.hasEnd,
      months: months ?? this.months,
      today: today,
      status: status ?? this.status,
      result: result ?? this.result,
    );
  }

  @override
  List<Object?> get props => [
    recurrence,
    amount,
    description,
    day,
    hasEnd,
    months,
    today,
    status,
    result,
  ];
}
