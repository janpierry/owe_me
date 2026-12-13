import 'package:intl/intl.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

/// The pt-BR words of "Repetir todo mês" (`docs/design/proposta.md` §3.7 C):
/// the rule, the counts and the dates, as the review, the history and the
/// "Repetições" pages write them.
abstract final class RecurrenceLabels {
  /// "1 mês", "10 meses".
  static String months(int count) => count == 1 ? '1 mês' : '$count meses';

  /// "Todo dia 12 · por 10 meses", or "Todo dia 12 · sem data para acabar"
  /// when [occurrences] is null (`AnotarResumoRepete`, `PessoaRepeticoes`).
  static String rule({required int dayOfMonth, required int? occurrences}) {
    final end = occurrences == null
        ? 'sem data para acabar'
        : 'por ${months(occurrences)}';
    return 'Todo dia $dayOfMonth · $end';
  }

  /// How a record made by [recurrence] repeats, after the ↻ of its history
  /// row (`PessoaHistorico`): "todo mês" when it has no end, or which one it
  /// is of how many ("2 de 10"). Null when [recurrence] isn't known.
  static String? occurrence(OweRecord record, RecurringOweRecord? recurrence) {
    if (recurrence == null) return null;
    final occurrences = recurrence.rule.occurrences;
    final period = record.recurrencePeriod;
    if (occurrences == null || period == null) return 'todo mês';
    final position = period.monthsSince(recurrence.rule.startPeriod) + 1;
    return '$position de $occurrences';
  }

  /// "10 de janeiro", for a date close enough that its year goes without
  /// saying ("Próxima: 10 de janeiro").
  static String dayAndMonth(DateTime date) =>
      DateFormat("d 'de' MMMM").format(date);

  /// "12 de setembro de 2027" ("Última: …", "até …").
  static String fullDate(DateTime date) =>
      DateFormat("d 'de' MMMM 'de' y").format(date);

  /// [dayAndMonth], with the year when it isn't [today]'s ("Terminou em 15
  /// de novembro").
  static String date(DateTime date, {required DateTime today}) =>
      date.year == today.year ? dayAndMonth(date) : fullDate(date);

  /// "outubro a dezembro", the months from [first] to [last]; with the year
  /// when it isn't [today]'s, or when they span two years. A single month is
  /// just its name ("dezembro").
  static String monthRange(
    YearMonth first,
    YearMonth last, {
    required DateTime today,
  }) {
    String name(YearMonth month, {required bool withYear}) {
      final date = DateTime(month.year, month.month);
      return DateFormat(withYear ? "MMMM 'de' y" : 'MMMM').format(date);
    }

    if (first == last) {
      return name(first, withYear: first.year != today.year);
    }
    if (first.year != last.year) {
      return '${name(first, withYear: true)} a ${name(last, withYear: true)}';
    }
    return '${name(first, withYear: false)} a '
        '${name(last, withYear: last.year != today.year)}';
  }
}
