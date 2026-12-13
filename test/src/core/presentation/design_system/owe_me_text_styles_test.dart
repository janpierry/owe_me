import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_text_styles.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Inter is bundled as a font asset', () async {
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    final inter = manifest.cast<Map<String, dynamic>>().singleWhere(
      (family) => family['family'] == 'Inter',
    );
    final asset = (inter['fonts'] as List).single['asset'] as String;

    // The manifest lists the URL-encoded path; the bundle takes the key as
    // declared in pubspec.yaml.
    final bytes = await rootBundle.load(Uri.decodeFull(asset));
    // A TrueType file starts with the sfnt version 0x00010000.
    expect(bytes.getUint32(0), 0x00010000);
  });

  group('display numerals', () {
    for (final (name, style, size, currency) in [
      (
        'numeroSaldo',
        OweMeTextStyles.numeroSaldo,
        52.0,
        OweMeTextStyles.numeroSaldoMoeda,
      ),
      (
        'numeroTotal',
        OweMeTextStyles.numeroTotal,
        48.0,
        OweMeTextStyles.numeroTotalMoeda,
      ),
    ]) {
      test('$name is Inter $size at weight 700, opsz 32, tabular', () {
        expect(style.fontFamily, 'Inter');
        expect(style.fontSize, size);
        expect(style.fontWeight, FontWeight.w700);
        expect(
          style.fontVariations,
          containsAll(const [
            FontVariation('wght', 700),
            FontVariation('opsz', 32),
          ]),
        );
        expect(style.fontFeatures, contains(const FontFeature('tnum')));
        expect(style.letterSpacing, closeTo(-0.025 * size, 0.001));
      });

      test('the "R\$" of $name is half the size, at weight 500', () {
        expect(currency.fontSize, size / 2);
        expect(currency.fontWeight, FontWeight.w500);
        expect(
          currency.fontVariations,
          contains(const FontVariation('wght', 500)),
        );
        expect(currency.letterSpacing, 0);
      });
    }
  });

  test('every token is Inter with no stray letter spacing', () {
    const bodyTokens = [
      OweMeTextStyles.tituloTela,
      OweMeTextStyles.tituloSecao,
      OweMeTextStyles.corpo,
      OweMeTextStyles.rotulo,
      OweMeTextStyles.secundario,
      OweMeTextStyles.legenda,
      OweMeTextStyles.botao,
      OweMeTextStyles.botaoTexto,
      OweMeTextStyles.valorLinha,
      OweMeTextStyles.valorSecundario,
    ];
    for (final style in bodyTokens) {
      expect(style.fontFamily, 'Inter');
      expect(style.letterSpacing, 0);
    }
    expect(OweMeTextStyles.marca.fontFamily, 'Inter');
  });

  test('sizes and line heights follow the proposal', () {
    void expectSize(TextStyle style, double size, double lineHeight) {
      expect(style.fontSize, size);
      expect(style.height! * size, closeTo(lineHeight, 0.001));
    }

    expectSize(OweMeTextStyles.marca, 26, 32);
    expectSize(OweMeTextStyles.tituloTela, 20, 28);
    expectSize(OweMeTextStyles.tituloSecao, 17, 24);
    expectSize(OweMeTextStyles.corpo, 16, 22);
    expectSize(OweMeTextStyles.rotulo, 14, 20);
    expectSize(OweMeTextStyles.secundario, 13, 18);
    expectSize(OweMeTextStyles.legenda, 12, 16);
    expectSize(OweMeTextStyles.botaoTexto, 15, 20);
  });
}
