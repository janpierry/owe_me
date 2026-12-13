import 'package:owe_me/src/core/error/exceptions/mapping_exceptions.dart';
import 'package:owe_me/src/domain/value_objects/year_month.dart';

/// Stores a [YearMonth] as `YYYY-MM` text: readable in the database, and it
/// sorts in calendar order, which the cursor update relies on.
class YearMonthAdapter {
  const YearMonthAdapter._();

  static final _format = RegExp(r'^(\d{4})-(\d{2})$');

  static String toStorage(YearMonth period) {
    final year = period.year.toString().padLeft(4, '0');
    final month = period.month.toString().padLeft(2, '0');
    return '$year-$month';
  }

  static YearMonth fromStorage(String value) {
    final match = _format.firstMatch(value);
    if (match != null) {
      final month = int.parse(match.group(2)!);
      if (month >= 1 && month <= 12) {
        return YearMonth(int.parse(match.group(1)!), month);
      }
    }
    throw DataIntegrityException('Invalid year-month "$value"');
  }
}
