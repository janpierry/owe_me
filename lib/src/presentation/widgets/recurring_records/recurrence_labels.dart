import 'package:intl/intl.dart';
import 'package:owe_me/src/core/presentation/formatters/money_formatter.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/domain/entities/recurring_owe_record.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';
import 'package:owe_me/src/presentation/models/record_flow/record_repetition.dart';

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

  /// The value of the review's "Repetir" row: "Não repete", or the rule on
  /// the record's [dayOfMonth] (`AnotarResumo`, `AnotarResumoRepete`).
  static String repetition(
    RecordRepetition repetition, {
    required int dayOfMonth,
  }) => switch (repetition) {
    NoRepetition() => 'Não repete',
    MonthlyRepetition(:final months) => rule(
      dayOfMonth: dayOfMonth,
      occurrences: months,
    ),
  };

  /// The "Repetir" sheet's explanation (`AnotarRepeticao`). A day a month
  /// can lack adds when the record comes then (§3.7 C, "Dia 31").
  static String sheetExplanation(int dayOfMonth) {
    final explanation =
        'A cada mês, no dia $dayOfMonth, o app cria esta anotação de novo. '
        'Ela aparece quando você abrir o app.';
    if (dayOfMonth < 29) return explanation;
    return '$explanation Nos meses sem dia $dayOfMonth, entra no último dia '
        'do mês.';
  }

  /// Under the months stepper: "Última: 12 de setembro de 2027 · total
  /// R$ 2.899,00" (`AnotarRepeticao`).
  static String lastOccurrence({
    required DateTime lastDate,
    required Money total,
  }) =>
      'Última: ${fullDate(lastDate)} · total '
      '${MoneyFormatter.toStringCurrency(total)}';

  /// The note under the review's balance when the record repeats
  /// (`AnotarResumoRepete`): "Depois, mais R\$ 289,90 todo dia 12, até 12 de
  /// setembro de 2027 (10 de 10)." With no end, "…todo dia 12, sem data para
  /// acabar.". A record dated months ago says how many are created right
  /// away (§3.7 C, "Data de início no passado").
  static String repetitionNote(
    RecurringOweRecord recurrence, {
    required int createdNow,
  }) {
    final rule = recurrence.rule;
    final amount = MoneyFormatter.toStringCurrency(recurrence.amount.value);
    final occurrences = rule.occurrences;
    final lastPeriod = rule.lastPeriod;
    final lastDate = lastPeriod == null
        ? null
        : fullDate(rule.dateFor(lastPeriod));
    if (occurrences != null && createdNow >= occurrences) {
      return 'Vai criar as $occurrences anotações agora, até $lastDate.';
    }
    final end = lastDate == null
        ? 'sem data para acabar'
        : 'até $lastDate ($occurrences de $occurrences)';
    final now = createdNow > 1 ? ' Vai criar $createdNow anotações agora.' : '';
    return 'Depois, mais $amount todo dia ${rule.dayOfMonth}, $end.$now';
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
