import 'package:equatable/equatable.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

/// One line of a person's history, grouped by month
/// (`docs/design/proposta.md` §3.7 B). `buildHistory` makes the list; the
/// person page draws each case.
sealed class HistoryItem extends Equatable {
  const HistoryItem();
}

/// What a month's header and its collapsed row both show: the month, how
/// many records it has and how much was noted in it.
final class MonthSummary extends Equatable {
  final YearMonth month;

  /// Every record of the month, payments included ("6 anotações").
  final int recordCount;

  /// "Anotado no mês": the "Me deve" amounts minus the "Eu devo" ones.
  /// Payments are left out: they show as rows and close the cycle, so this
  /// answers "how much did Ana take from me in November?". Negative when
  /// "Eu devo" weighs more.
  final Money notedInMonth;

  /// Whether the month is from another year than today's, so its name
  /// carries the year ("Dezembro de 2025").
  final bool showsYear;

  const MonthSummary({
    required this.month,
    required this.recordCount,
    required this.notedInMonth,
    required this.showsYear,
  });

  @override
  List<Object?> get props => [month, recordCount, notedInMonth, showsYear];
}

/// The header of an open month, followed by its [RecordItem]s.
final class MonthHeader extends HistoryItem {
  final MonthSummary summary;

  /// Whether this is an older month the user expanded, so tapping the header
  /// collapses it again. The current and previous months are always open.
  final bool isCollapsible;

  const MonthHeader(this.summary, {this.isCollapsible = false});

  @override
  List<Object?> get props => [summary, isCollapsible];
}

/// A record under its month's [MonthHeader].
final class RecordItem extends HistoryItem {
  final MonetaryRecord record;

  /// The recurrence that made [record], when it came from one and it is
  /// known.
  final RecurringOweRecord? recurrence;

  const RecordItem(this.record, {this.recurrence});

  @override
  List<Object?> get props => [record, recurrence];
}

/// An older month folded into one row, without its records; tapping it
/// expands the month.
final class CollapsedMonth extends HistoryItem {
  final MonthSummary summary;

  const CollapsedMonth(this.summary);

  @override
  List<Object?> get props => [summary];
}
