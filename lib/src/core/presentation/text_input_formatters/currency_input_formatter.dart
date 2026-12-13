import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class CurrencyInputFormatter extends TextInputFormatter {
  /// Whether the text starts with "R$". Off where the field draws the symbol
  /// apart, smaller, as the record flow's amount does.
  final bool withSymbol;

  int _numericValue = 0;
  final _maxDigits = 14;

  CurrencyInputFormatter({this.withSymbol = true});

  String formatNumber(int valueInCents) {
    //TODO adapt this to the user's locale
    final ptBRFormatter = withSymbol
        ? NumberFormat.currency(
            locale: "pt_BR",
            symbol: "R\$",
            decimalDigits: 2,
          )
        : NumberFormat.decimalPatternDigits(locale: "pt_BR", decimalDigits: 2);
    // final enUSFormatter = NumberFormat.currency(
    //   locale: "en_US",
    //   symbol: "\$",
    //   decimalDigits: 2,
    // );
    return ptBRFormatter.format(valueInCents / 100).trim();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String newText = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    if (newText.length > _maxDigits) {
      newText = newText.substring(0, _maxDigits);
    }

    _numericValue = int.tryParse(newText) ?? 0;

    final formatted = formatNumber(_numericValue);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
