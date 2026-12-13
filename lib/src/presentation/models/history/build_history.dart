import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/enums/owe_type.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/models/history/history_item.dart';

/// Groups a person's [records] by month for the history
/// (`docs/design/proposta.md` §3.7 B and §7.3).
///
/// Months come newest first, each as a [MonthHeader] followed by its
/// [RecordItem]s, newest first. The month of [now] (the clock when null) and
/// the one before it are open. An older month is a single [CollapsedMonth],
/// unless it is in [expandedMonths].
///
/// A record made by one of [recurrences] carries it, so its row can say how
/// it repeats.
///
/// Everything comes from the records themselves: there is no running balance.
List<HistoryItem> buildHistory(
  List<MonetaryRecord> records, {
  DateTime? now,
  Set<YearMonth> expandedMonths = const {},
  List<RecurringOweRecord> recurrences = const [],
}) {
  final recurrencesById = {
    for (final recurrence in recurrences)
      if (recurrence.id case final id?) id: recurrence,
  };
  final today = YearMonth.fromDate(now ?? DateTime.now());
  final firstOpenMonth = today.plusMonths(-1);

  final recordsByMonth = <YearMonth, List<MonetaryRecord>>{};
  for (final record in [...records]..sort(_newestFirst)) {
    recordsByMonth
        .putIfAbsent(YearMonth.fromDate(record.date), () => [])
        .add(record);
  }

  // A map literal keeps insertion order, so the months are newest first too.
  return [
    for (final MapEntry(key: month, value: monthRecords)
        in recordsByMonth.entries)
      ..._monthItems(
        MonthSummary(
          month: month,
          recordCount: monthRecords.length,
          notedInMonth: _notedIn(monthRecords),
          showsYear: month.year != today.year,
        ),
        monthRecords,
        isOlder: month < firstOpenMonth,
        isExpanded: expandedMonths.contains(month),
        recurrencesById: recurrencesById,
      ),
  ];
}

List<HistoryItem> _monthItems(
  MonthSummary summary,
  List<MonetaryRecord> records, {
  required bool isOlder,
  required bool isExpanded,
  required Map<int, RecurringOweRecord> recurrencesById,
}) {
  if (isOlder && !isExpanded) return [CollapsedMonth(summary)];
  return [
    MonthHeader(summary, isCollapsible: isOlder),
    for (final record in records)
      RecordItem(record, recurrence: _recurrenceOf(record, recurrencesById)),
  ];
}

RecurringOweRecord? _recurrenceOf(
  MonetaryRecord record,
  Map<int, RecurringOweRecord> recurrencesById,
) => switch (record) {
  OweRecord(:final recurrenceId?) => recurrencesById[recurrenceId],
  _ => null,
};

/// Newest date first; on the same date, the record added last (higher id).
int _newestFirst(MonetaryRecord a, MonetaryRecord b) {
  final byDate = b.date.compareTo(a.date);
  if (byDate != 0) return byDate;
  return (b.id ?? -1).compareTo(a.id ?? -1);
}

/// "Me deve" minus "Eu devo"; payments don't count.
Money _notedIn(List<MonetaryRecord> records) {
  var noted = Money.zero;
  for (final record in records) {
    if (record case OweRecord(:final oweType, :final amount)) {
      noted = switch (oweType) {
        OweType.debt => noted + amount.value,
        OweType.credit => noted - amount.value,
      };
    }
  }
  return noted;
}
