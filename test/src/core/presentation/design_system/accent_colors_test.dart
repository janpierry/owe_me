import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/accent_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';

void main() {
  const light = OweMePalette.light;
  const dark = OweMePalette.dark;

  group('AccentColors', () {
    final lightColors = AccentColors.fromPalette(light);
    final darkColors = AccentColors.fromPalette(dark);

    test('copyWith replaces only the given colors', () {
      const red = Color(0xFFFF0000);
      final copy = lightColors.copyWith(acentoTexto: red);

      expect(copy.acentoTexto, red);
      expect(copy.acento, light.acento);
      expect(copy.noAcento, light.noAcento);
      expect(copy.acentoPressionado, light.acentoPressionado);
      expect(copy.acentoFundo, light.acentoFundo);
      expect(copy.sombraAnotar, light.sombraAnotar);
    });

    test('lerp goes from one mode to the other', () {
      expect(lightColors.lerp(darkColors, 0).acentoTexto, light.acentoTexto);
      expect(lightColors.lerp(darkColors, 1).acentoTexto, dark.acentoTexto);
      expect(lightColors.lerp(darkColors, 1).sombraAnotar, dark.sombraAnotar);
      expect(lightColors.lerp(null, 0.5), same(lightColors));
    });
  });
}
