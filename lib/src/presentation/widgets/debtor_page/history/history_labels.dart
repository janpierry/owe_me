import 'package:owe_me/src/core/presentation/extensions/payment_method_ui_extensions.dart';
import 'package:owe_me/src/domain/entities/monetary_record.dart';
import 'package:owe_me/src/presentation/models/enums/record_kind.dart';
import 'package:owe_me/src/presentation/models/history/history_item.dart';

/// The pt-BR words of a person's history (`PessoaHistorico`).
///
/// Month and weekday names are spelled out here rather than taken from
/// `intl`: its pt-BR names are lowercase and its short weekdays end in a
/// period ("qua."), where the design writes "Dezembro" and "Qua".
abstract final class HistoryLabels {
  static const List<String> _months = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  /// Indexed by [DateTime.weekday] − 1: Monday first.
  static const List<String> _weekdays = [
    'Seg',
    'Ter',
    'Qua',
    'Qui',
    'Sex',
    'Sáb',
    'Dom',
  ];

  /// "Dezembro", or "Dezembro de 2025" for a month of another year.
  static String month(MonthSummary summary) {
    final name = _months[summary.month.month - 1];
    return summary.showsYear ? '$name de ${summary.month.year}' : name;
  }

  /// "6 anotações", or "1 anotação".
  static String recordCount(int count) =>
      count == 1 ? '1 anotação' : '$count anotações';

  /// What a collapsed month says to a screen reader: "Mostrar 4 anotações de
  /// outubro".
  static String expandMonth(MonthSummary summary) =>
      'Mostrar ${recordCount(summary.recordCount)} de '
      '${month(summary).toLowerCase()}';

  /// The title of a record's row: its description, "Sem descrição", or
  /// "Me pagou" for a payment.
  static String recordTitle(MonetaryRecord record) => switch (record) {
    OweRecord(:final description) => description ?? 'Sem descrição',
    PaymentRecord() => RecordKind.theyPaidMe.label,
  };

  /// The line under a record's title: the day, then the type, or the method
  /// for a payment ("Qua, 9 · Me deve", "Hoje · Me deve", "Sáb, 5 · Pix").
  /// The month is in the header above, so the day is enough.
  static String recordSubtitle(MonetaryRecord record, {required DateTime now}) {
    final what = switch (record) {
      OweRecord() => RecordKind.fromRecord(record).label,
      PaymentRecord(:final paymentMethod) => paymentMethod.label,
    };
    return '${day(record.date, now: now)} · $what';
  }

  /// "Hoje" for [now]'s day, otherwise the short weekday and the day of the
  /// month ("Qua, 9").
  static String day(DateTime date, {required DateTime now}) {
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    if (isToday) return 'Hoje';
    return '${_weekdays[date.weekday - 1]}, ${date.day}';
  }
}
