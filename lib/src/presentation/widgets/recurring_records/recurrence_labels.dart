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

  /// "1 anotada", "3 anotadas": how many records a recurrence created.
  static String recorded(int count) =>
      count == 1 ? '1 anotada' : '$count anotadas';

  /// The first line under a recurrence's name in "Repetições"
  /// (`PessoaRepeticoes`): the rule while it is active ("Todo dia 10 · sem
  /// data para acabar"); once ended, how far it went ("Todo dia 15 · 2 de
  /// 2", or "Todo dia 10 · 3 anotadas" with no end).
  static String listRule(RecurringOweRecord recurrence) {
    final rule = recurrence.rule;
    if (recurrence.isActive) {
      return RecurrenceLabels.rule(
        dayOfMonth: rule.dayOfMonth,
        occurrences: rule.occurrences,
      );
    }
    final count = recurrence.generatedCount;
    final occurrences = rule.occurrences;
    final progress = occurrences == null
        ? recorded(count)
        : '$count de $occurrences';
    return 'Todo dia ${rule.dayOfMonth} · $progress';
  }

  /// The second line: "Próxima: 10 de janeiro · 3 anotadas", or "Terminou
  /// em 15 de novembro" (`PessoaRepeticoes`).
  static String listStatus(
    RecurringOweRecord recurrence, {
    required DateTime today,
  }) {
    final next = recurrence.nextPeriod;
    if (next != null) {
      return 'Próxima: ${dayAndMonth(recurrence.rule.dateFor(next))} · '
          '${recorded(recurrence.generatedCount)}';
    }
    final ended = endDate(recurrence);
    return ended == null
        ? 'Encerrada'
        : 'Terminou em ${date(ended, today: today)}';
  }

  /// When [recurrence] stopped: the date of its last record once it
  /// reached its limit, otherwise the day it was ended. Null while active.
  static DateTime? endDate(RecurringOweRecord recurrence) {
    if (recurrence.isActive) return null;
    final last = recurrence.lastGeneratedPeriod;
    if (recurrence.hasReachedLimit && last != null) {
      return recurrence.rule.dateFor(last);
    }
    return recurrence.endedAt;
  }

  /// The note of "Editar repetição" (`EditarRepeticao`): "Vale a partir da
  /// próxima, em 10 de janeiro. As 3 já anotadas (outubro a dezembro)
  /// continuam com R\$ 15,00." A limit already reached says it ends now.
  static String editNote({
    required DateTime? nextDate,
    required int recordedCount,
    required (YearMonth, YearMonth)? recordedMonths,
    required Money amountBefore,
    required bool endsNow,
    required int limit,
    required DateTime today,
  }) {
    final amount = MoneyFormatter.toStringCurrency(amountBefore);
    final range = recordedMonths == null
        ? ''
        : ' (${monthRange(recordedMonths.$1, recordedMonths.$2, today: today)})';
    final kept = switch (recordedCount) {
      0 => '',
      1 => ' A que já foi anotada$range continua com $amount.',
      _ => ' As $recordedCount já anotadas$range continuam com $amount.',
    };
    if (endsNow || nextDate == null) {
      return 'Com ${months(limit)}, ela termina agora.$kept';
    }
    return 'Vale a partir da próxima, em ${dayAndMonth(nextDate)}.$kept';
  }

  /// The question before "Encerrar": what stays.
  static String endConfirmation(int recordedCount) => switch (recordedCount) {
    0 => 'Ela para de criar anotações.',
    1 => 'Ela para de criar anotações. A que já foi anotada fica.',
    _ => 'Ela para de criar anotações. As $recordedCount já anotadas ficam.',
  };
}
