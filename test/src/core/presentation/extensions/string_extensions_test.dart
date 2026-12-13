import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/extensions/string_extensions.dart';

void main() {
  group('removeDiacritics', () {
    test('takes the accents off Portuguese letters', () {
      expect('Açaí'.removeDiacritics(), 'Acai');
      expect('Pão de queijo'.removeDiacritics(), 'Pao de queijo');
      expect('ÀÉÎÕÜ àéîõü'.removeDiacritics(), 'AEIOU aeiou');
      expect('Ç ç Ñ ñ'.removeDiacritics(), 'C c N n');
    });

    test('keeps the case', () {
      expect('ÁGUA água'.removeDiacritics(), 'AGUA agua');
    });

    test('drops combining accents of decomposed text', () {
      // "a" followed by a combining acute accent, as some keyboards send it.
      expect('Acái'.removeDiacritics(), 'Acai');
    });

    test('leaves everything else as it is', () {
      expect('Uber 2x · R\$ 15 🍕'.removeDiacritics(), 'Uber 2x · R\$ 15 🍕');
      expect(''.removeDiacritics(), '');
    });
  });
}
