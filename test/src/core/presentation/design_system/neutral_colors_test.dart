import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:owe_me/src/core/presentation/design_system/neutral_colors.dart';
import 'package:owe_me/src/core/presentation/design_system/owe_me_palette.dart';

void main() {
  const light = OweMePalette.light;
  const dark = OweMePalette.dark;

  group('NeutralColors', () {
    final lightColors = NeutralColors.fromPalette(light);
    final darkColors = NeutralColors.fromPalette(dark);

    test('copyWith replaces only the given colors', () {
      const red = Color(0xFFFF0000);
      final copy = lightColors.copyWith(tinta: red);

      expect(copy.tinta, red);
      expect(copy.papel, light.papel);
      expect(copy.superficie2, light.superficie2);
      expect(copy.contornoSuave, light.contornoSuave);
      expect(copy.veu, light.veu);
    });

    test('lerp goes from one mode to the other', () {
      expect(lightColors.lerp(darkColors, 0).papel, light.papel);
      expect(lightColors.lerp(darkColors, 1).papel, dark.papel);
      expect(lightColors.lerp(darkColors, 1).tinta, dark.tinta);
      expect(lightColors.lerp(null, 0.5), same(lightColors));
    });
  });
}
