import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/text_input_formatters/currency_input_formatter.dart';

void main() {
  String type(CurrencyInputFormatter formatter, String text) => formatter
      .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text))
      .text;

  group('CurrencyInputFormatter', () {
    test('starts with "R\$" by default', () {
      final formatter = CurrencyInputFormatter();

      expect(formatter.formatNumber(3200), 'R\$ 32,00');
    });

    test('without the symbol, shows only the number in pt-BR', () {
      final formatter = CurrencyInputFormatter(withSymbol: false);

      expect(formatter.formatNumber(0), '0,00');
      expect(formatter.formatNumber(3200), '32,00');
      expect(formatter.formatNumber(123456), '1.234,56');
    });

    test('fills the digits from the cents and keeps the cursor at the end', () {
      final formatter = CurrencyInputFormatter(withSymbol: false);

      final value = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '0,005'),
      );

      expect(value.text, '0,05');
      expect(value.selection, const TextSelection.collapsed(offset: 4));
      expect(type(formatter, '32,005'), '320,05');
    });

    test('stops at 14 digits', () {
      final formatter = CurrencyInputFormatter(withSymbol: false);

      expect(type(formatter, '1234567890123456'), '123.456.789.012,34');
    });
  });
}
