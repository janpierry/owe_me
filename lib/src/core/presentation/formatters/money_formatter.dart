import 'package:intl/intl.dart';
import 'package:owe_me/src/domain/value_objects/money.dart';

class MoneyFormatter {
  MoneyFormatter._();

  static String toStringCurrency(Money money) {
    final formatter = NumberFormat.simpleCurrency(locale: 'pt_BR');
    return formatter.format(money.inReal);
  }
}
