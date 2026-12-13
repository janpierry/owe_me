/// The "Quando" chips of the record flow's review: Hoje, Ontem, or another
/// past date from the date picker (`docs/design/proposta.md` §3.4).
enum RecordDateOption {
  today(label: 'Hoje'),
  yesterday(label: 'Ontem'),

  /// Any earlier day. Once picked, its chip shows the date instead of the
  /// label.
  other(label: 'Outra data');

  /// pt-BR text of the chip.
  final String label;

  const RecordDateOption({required this.label});

  /// The chip that stands for [date], seen on [today]. Only the calendar day
  /// counts, not the time.
  static RecordDateOption of(DateTime date, {required DateTime today}) {
    final day = dayOf(date);
    final todayDay = dayOf(today);
    if (day == todayDay) return RecordDateOption.today;
    if (day == dayBefore(todayDay)) return RecordDateOption.yesterday;
    return RecordDateOption.other;
  }

  /// The calendar day of [date], at midnight.
  static DateTime dayOf(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// The day before [day], at midnight. Crosses months and years.
  static DateTime dayBefore(DateTime day) =>
      DateTime(day.year, day.month, day.day - 1);
}
