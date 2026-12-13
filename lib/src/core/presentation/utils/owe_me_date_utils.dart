import 'package:intl/intl.dart';
import 'package:owe_me/src/core/presentation/extensions/string_extensions.dart';

class OweMeDateUtils {
  OweMeDateUtils._();

  static String getFormattedDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  /// A day in a few words, as the "Outra data" chip shows it once a date is
  /// picked: "Qui, 10 de dez." (`EditarOcorrencia`). A day from a year other
  /// than [today]'s ends with the year: "Sex, 10 de jan. de 2025".
  static String shortDate(DateTime date, {required DateTime today}) {
    // pt-BR abbreviates weekdays in lower case with a dot ("qui."); the chip
    // starts with a capital and drops the dot.
    final weekday = DateFormat.E().format(date).replaceAll('.', '');
    final pattern = date.year == today.year
        ? "d 'de' MMM"
        : "d 'de' MMM 'de' y";
    final day = DateFormat(pattern).format(date);
    return '${weekday.capitalize()}, $day';
  }
}
