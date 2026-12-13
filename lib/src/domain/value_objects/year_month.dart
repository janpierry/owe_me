import 'package:equatable/equatable.dart';

/// A calendar month with no day: the period a recurrence creates one record
/// for.
///
/// Always valid: like [DateTime], the constructor carries an out-of-range
/// [month] into the year, so `YearMonth(2026, 13)` is January 2027.
class YearMonth extends Equatable implements Comparable<YearMonth> {
  final int year;

  /// 1 (January) to 12 (December).
  final int month;

  const YearMonth._(this.year, this.month);

  factory YearMonth(int year, int month) {
    final index = year * 12 + month - 1;
    // Floor division, so months before year 0 still land in 1..12.
    final monthIndex = index % 12;
    return YearMonth._((index - monthIndex) ~/ 12, monthIndex + 1);
  }

  factory YearMonth.fromDate(DateTime date) =>
      YearMonth._(date.year, date.month);

  int get _index => year * 12 + month - 1;

  YearMonth get next => plusMonths(1);

  YearMonth plusMonths(int months) => YearMonth(year, month + months);

  /// How many months [other] is before this one (negative when it's after).
  int monthsSince(YearMonth other) => _index - other._index;

  int get daysInMonth => DateTime.utc(year, month + 1, 0).day;

  bool operator <(YearMonth other) => _index < other._index;

  bool operator <=(YearMonth other) => _index <= other._index;

  bool operator >(YearMonth other) => _index > other._index;

  bool operator >=(YearMonth other) => _index >= other._index;

  @override
  int compareTo(YearMonth other) => _index.compareTo(other._index);

  @override
  List<Object?> get props => [year, month];

  @override
  String toString() => '$year-${month.toString().padLeft(2, '0')}';
}
